"""Detect breath/exhale tails after the spoken word in MP3 assets.

Reads each MP3 via ffmpeg (decoded to mono 22.05kHz f32 PCM on stdout),
computes a short-window RMS envelope in dBFS, segments speech vs silence,
and reports any trailing "tail" segment that looks like a breath after a
pause.

Usage:
    python analyze.py <file_or_dir> [--json out.json] [--csv out.csv]
                                    [--debug]                # per-frame envelope dump for a single file
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import os
import subprocess
import sys
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Iterable

import numpy as np

# --- decoding -----------------------------------------------------------------

SAMPLE_RATE = 22050  # one channel is plenty for envelope work


def decode_mono(path: Path) -> np.ndarray:
    """Decode an MP3 to mono float32 samples in [-1, 1]."""
    cmd = [
        "ffmpeg",
        "-v", "error",
        "-i", str(path),
        "-f", "f32le",
        "-ac", "1",
        "-ar", str(SAMPLE_RATE),
        "-",
    ]
    proc = subprocess.run(cmd, capture_output=True, check=True)
    return np.frombuffer(proc.stdout, dtype=np.float32)


# --- envelope -----------------------------------------------------------------

WINDOW_MS = 20
HOP_MS = 10
DBFS_FLOOR = -100.0  # clamp log10 of zero


def rms_envelope(samples: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Return (times_seconds, dbfs) for non-overlapping-ish RMS frames."""
    win = max(1, SAMPLE_RATE * WINDOW_MS // 1000)
    hop = max(1, SAMPLE_RATE * HOP_MS // 1000)
    n = (len(samples) - win) // hop + 1
    if n <= 0:
        return np.zeros(0), np.zeros(0)
    # Vectorised stride view to compute RMS per hop.
    starts = np.arange(n) * hop
    # Use cumulative sum of squares to avoid copying windows.
    sq = np.square(samples, dtype=np.float64)
    csum = np.concatenate(([0.0], np.cumsum(sq)))
    sums = csum[starts + win] - csum[starts]
    rms = np.sqrt(sums / win)
    with np.errstate(divide="ignore"):
        db = 20.0 * np.log10(np.where(rms > 0, rms, 1e-12))
    db = np.maximum(db, DBFS_FLOOR)
    times = (starts + win / 2) / SAMPLE_RATE
    return times, db


# --- segmentation -------------------------------------------------------------

@dataclass
class Segment:
    start: float
    end: float
    peak_db: float


def find_segments(times: np.ndarray, db: np.ndarray, threshold_db: float,
                  min_gap_ms: int = 80, min_seg_ms: int = 40) -> list[Segment]:
    """Return contiguous voiced regions above threshold (after gap merging)."""
    if len(db) == 0:
        return []
    voiced = db > threshold_db
    segs: list[Segment] = []
    i = 0
    n = len(voiced)
    while i < n:
        if not voiced[i]:
            i += 1
            continue
        j = i
        while j < n and voiced[j]:
            j += 1
        segs.append(Segment(float(times[i]), float(times[j - 1]),
                             float(db[i:j].max())))
        i = j
    # Merge segments separated by short gaps.
    merged: list[Segment] = []
    gap_s = min_gap_ms / 1000.0
    for s in segs:
        if merged and s.start - merged[-1].end <= gap_s:
            prev = merged[-1]
            merged[-1] = Segment(prev.start, s.end, max(prev.peak_db, s.peak_db))
        else:
            merged.append(s)
    # Drop fragments shorter than min_seg_ms.
    min_s = min_seg_ms / 1000.0
    return [s for s in merged if (s.end - s.start) >= min_s]


# --- analysis -----------------------------------------------------------------

@dataclass
class TailReport:
    path: str
    duration_s: float
    noise_floor_db: float
    silence_thresh_db: float
    main_peak_s: float
    main_peak_db: float
    main_end_s: float               # start of the first deep silence after the peak
    pause_end_s: float | None       # end of that silence (= tail start if any)
    pause_ms: float | None
    tail_end_s: float | None
    tail_peak_db: float | None
    tail_ratio_db: float | None     # tail_peak - main_peak (negative => quieter)
    cut_at_s: float | None          # recommended trim point (middle of pause)
    suspect: bool
    reason: str


# Minimum length (in 10ms frames) of a contiguous run BELOW silence_thresh
# that we consider a real pause. 2 frames = 20ms covers narrow gaps like
# the one in guide.mp3; the listening test confirmed they're real silences.
SILENCE_MIN_FRAMES = 2


def _first_silence_after(db: np.ndarray, start_idx: int,
                         silence_thresh: float) -> tuple[int, int] | None:
    """Return (start_idx, end_idx) of the first silence run >= SILENCE_MIN_FRAMES
    at or after start_idx, or None."""
    n = len(db)
    i = start_idx
    while i < n:
        if db[i] <= silence_thresh:
            j = i
            while j < n and db[j] <= silence_thresh:
                j += 1
            if j - i >= SILENCE_MIN_FRAMES:
                return i, j
            i = j
        else:
            i += 1
    return None


def analyze_file(path: Path) -> TailReport:
    samples = decode_mono(path)
    duration = len(samples) / SAMPLE_RATE
    times, db = rms_envelope(samples)
    if len(db) == 0:
        return TailReport(str(path), duration, DBFS_FLOOR, DBFS_FLOOR,
                          0.0, DBFS_FLOOR, 0.0, None, None, None, None,
                          None, None, False, "empty")

    # Noise floor: median of quietest 15% of frames.
    sorted_db = np.sort(db)
    floor_cut = max(1, int(len(sorted_db) * 0.15))
    noise_floor = float(np.median(sorted_db[:floor_cut]))
    # Anything within +10 dB of the floor counts as silence - picks up the
    # narrow 20-30ms dips between word and breath without being so loose
    # that internal consonant releases register as a pause.
    silence_thresh = noise_floor + 10.0

    # Main peak - loudest single frame.
    peak_idx = int(np.argmax(db))
    main_peak_db = float(db[peak_idx])
    main_peak_s = float(times[peak_idx])

    # Walk forward through ALL silence runs after the peak. For each one,
    # peek at what follows: if it's still loud (word-continuation), advance
    # past it and try the next pause. If it's quiet enough to be a breath
    # (or the file just ends), use this pause as the trim point.
    n = len(db)
    cursor = peak_idx
    chosen_silence: tuple[int, int] | None = None
    chosen_tail_end_idx: int | None = None
    chosen_tail_peak_db: float | None = None
    while cursor < n:
        silence = _first_silence_after(db, cursor, silence_thresh)
        if silence is None:
            break
        silence_start, silence_end = silence
        if silence_end >= n:
            # File ends in silence - clean trailing pad, no tail.
            chosen_silence = (silence_start, silence_end)
            chosen_tail_end_idx = None
            chosen_tail_peak_db = None
            break
        # Inspect what comes after this pause.
        next_silence = _first_silence_after(db, silence_end, silence_thresh)
        tail_end_idx = next_silence[0] if next_silence else n
        peek_peak = float(db[silence_end:tail_end_idx].max())
        peek_ratio = peek_peak - main_peak_db
        if peek_ratio > -28.0:
            # Loud - word continues. Skip and look for the next pause.
            cursor = tail_end_idx
            continue
        # Quiet enough to be a breath (or near-noise) - accept this pause.
        chosen_silence = (silence_start, silence_end)
        chosen_tail_end_idx = tail_end_idx
        chosen_tail_peak_db = peek_peak
        break

    if chosen_silence is None:
        return TailReport(
            path=str(path), duration_s=round(duration, 3),
            noise_floor_db=round(noise_floor, 1),
            silence_thresh_db=round(silence_thresh, 1),
            main_peak_s=round(main_peak_s, 3),
            main_peak_db=round(main_peak_db, 1),
            main_end_s=round(duration, 3),
            pause_end_s=None, pause_ms=None,
            tail_end_s=None, tail_peak_db=None, tail_ratio_db=None,
            cut_at_s=None, suspect=False, reason="no-silence-after-peak",
        )

    silence_start, silence_end = chosen_silence
    main_end = float(times[silence_start])
    pause_end_idx = min(silence_end, len(times) - 1)
    pause_end = float(times[pause_end_idx])
    pause_ms = (pause_end - main_end) * 1000.0

    if chosen_tail_end_idx is None:
        # File ended at the silence run - nothing to trim past the word.
        return TailReport(
            path=str(path), duration_s=round(duration, 3),
            noise_floor_db=round(noise_floor, 1),
            silence_thresh_db=round(silence_thresh, 1),
            main_peak_s=round(main_peak_s, 3),
            main_peak_db=round(main_peak_db, 1),
            main_end_s=round(main_end, 3),
            pause_end_s=round(pause_end, 3),
            pause_ms=round(pause_ms, 0),
            tail_end_s=None, tail_peak_db=None, tail_ratio_db=None,
            cut_at_s=None, suspect=False, reason="clean",
        )

    tail_peak_db = chosen_tail_peak_db  # type: ignore[assignment]
    tail_end_s = float(times[chosen_tail_end_idx - 1])
    tail_dur_ms = (tail_end_s - pause_end) * 1000.0
    tail_ratio = tail_peak_db - main_peak_db
    # Real breaths leave clean silence after them. If the tail runs all
    # the way to the end of the file without ≥60 ms of trailing silence,
    # it's almost always a sustained sonorant (/r/, /m/, /n/) - i.e. still
    # part of the word - caught by a narrow internal pause.
    trailing_silence_ms = (duration - tail_end_s) * 1000.0

    # Classification - calibrated on listening tests:
    #   ratio  -28..-45 dB  → breath
    #   ratio  > -28 dB     → still part of the word
    #   ratio  < -45 dB     → noise/artifact
    in_ratio_window = -45.0 <= tail_ratio <= -28.0
    in_peak_window = -55.0 <= tail_peak_db <= -38.0
    above_floor = tail_peak_db >= noise_floor + 10.0
    has_trailing_silence = trailing_silence_ms >= 60.0

    if (above_floor
            and tail_dur_ms <= 500
            and has_trailing_silence
            and in_ratio_window
            and in_peak_window):
        suspect = True
        reason = "breath-tail"
    elif not has_trailing_silence:
        suspect = False
        reason = "no-trailing-silence"
    elif tail_ratio > -28.0:
        suspect = False
        reason = "word-continuation"
    elif tail_ratio < -45.0:
        suspect = False
        reason = "noise-or-artifact"
    else:
        suspect = False
        reason = "low-confidence-tail"

    # Cut point: middle of the silence run. This is guaranteed-safe by
    # construction (silence_thresh ≤ noise_floor + 10 dB).
    cut_at = (main_end + pause_end) / 2.0

    return TailReport(
        path=str(path), duration_s=round(duration, 3),
        noise_floor_db=round(noise_floor, 1),
        silence_thresh_db=round(silence_thresh, 1),
        main_peak_s=round(main_peak_s, 3),
        main_peak_db=round(main_peak_db, 1),
        main_end_s=round(main_end, 3),
        pause_end_s=round(pause_end, 3),
        pause_ms=round(pause_ms, 0),
        tail_end_s=round(tail_end_s, 3) if suspect else None,
        tail_peak_db=round(tail_peak_db, 1) if suspect else None,
        tail_ratio_db=round(tail_ratio, 1),
        cut_at_s=round(cut_at, 3) if suspect else None,
        suspect=suspect, reason=reason,
    )


def iter_mp3s(target: Path) -> Iterable[Path]:
    if target.is_file():
        yield target
        return
    yield from sorted(target.rglob("*.mp3"))


def dump_debug(path: Path) -> None:
    samples = decode_mono(path)
    times, db = rms_envelope(samples)
    print(f"file: {path}")
    print(f"duration: {len(samples) / SAMPLE_RATE:.3f}s  frames: {len(db)}")
    for t, d in zip(times, db):
        print(f"  {t:6.3f}s  {d:7.2f} dBFS")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("target", type=Path,
                    help="MP3 file or directory to scan")
    ap.add_argument("--json", type=Path, default=None)
    ap.add_argument("--csv", type=Path, default=None)
    ap.add_argument("--debug", action="store_true",
                    help="Print per-frame envelope for a single file")
    args = ap.parse_args()

    if args.debug:
        if not args.target.is_file():
            print("--debug expects a file", file=sys.stderr)
            return 2
        dump_debug(args.target)
        return 0

    reports: list[TailReport] = []
    for mp3 in iter_mp3s(args.target):
        try:
            reports.append(analyze_file(mp3))
        except subprocess.CalledProcessError as e:
            print(f"decode failed: {mp3}: {e.stderr.decode(errors='ignore')}",
                  file=sys.stderr)

    suspects = [r for r in reports if r.suspect]
    print(f"scanned: {len(reports)}  suspects: {len(suspects)}")
    for r in suspects:
        print(f"  ! {r.path}")
        print(f"      duration={r.duration_s}s  main_end={r.main_end_s}s "
              f"pause={r.pause_ms}ms  tail_end={r.tail_end_s}s  "
              f"ratio={r.tail_ratio_db}dB  cut@{r.cut_at_s}s")

    for output in (args.json, args.csv):
        if output:
            output.parent.mkdir(parents=True, exist_ok=True)
    if args.json:
        args.json.write_text(json.dumps([asdict(r) for r in reports],
                                         indent=2, ensure_ascii=False),
                              encoding="utf-8")
    if args.csv:
        with args.csv.open("w", newline="", encoding="utf-8") as fh:
            w = csv.writer(fh)
            w.writerow(list(asdict(reports[0]).keys()) if reports else [])
            for r in reports:
                w.writerow(list(asdict(r).values()))
    return 0


if __name__ == "__main__":
    sys.exit(main())
