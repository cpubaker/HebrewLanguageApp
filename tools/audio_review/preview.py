"""Generate a preview folder with original + trimmed pairs for A/B listening.

Picks samples across the tail-loudness range so you can sanity-check the
trim point on obvious and borderline cases at once.

Usage:
    python preview.py <reports.json> <out_dir> [--include name1,name2,...]
                                              [--count N]
                                              [--all-suspects]
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

# Fade-out length applied to the tail of the trimmed file.
FADE_OUT_MS = 60


def trim_file(src: Path, dst: Path, cut_at_s: float) -> None:
    """Trim `src` to `cut_at_s` seconds with a short fade-out into silence."""
    cut = max(0.05, float(cut_at_s))
    fade_dur = FADE_OUT_MS / 1000.0
    fade_start = max(0.0, cut - fade_dur)
    cmd = [
        "ffmpeg", "-v", "error", "-y",
        "-i", str(src),
        "-t", f"{cut:.3f}",
        "-af", f"afade=t=out:st={fade_start:.3f}:d={fade_dur:.3f}",
        "-c:a", "libmp3lame", "-b:a", "128k",
        str(dst),
    ]
    subprocess.run(cmd, check=True)


def pick_samples(reports: list[dict], count: int,
                 include: list[str]) -> list[dict]:
    suspects = [r for r in reports if r["suspect"]]
    suspects.sort(key=lambda r: r["tail_peak_db"], reverse=True)
    by_name = {Path(r["path"]).stem: r for r in suspects}
    chosen: list[dict] = []
    seen: set[str] = set()
    for name in include:
        r = by_name.get(name)
        if r and name not in seen:
            chosen.append(r)
            seen.add(name)
    remaining = count - len(chosen)
    if remaining > 0 and suspects:
        # Spread the rest across the sorted list: loudest, then ~25%, ~50%,
        # ~75%, quietest, plus interpolated picks.
        step = max(1, len(suspects) // remaining)
        i = 0
        while remaining > 0 and i < len(suspects):
            r = suspects[i]
            name = Path(r["path"]).stem
            if name not in seen:
                chosen.append(r)
                seen.add(name)
                remaining -= 1
            i += step
    return chosen


HTML_TEMPLATE = """<!doctype html>
<html lang="uk">
<head>
<meta charset="utf-8">
<title>Audio tail review - {count} files</title>
<style>
  body {{ font-family: -apple-system, Segoe UI, sans-serif; max-width: 980px;
         margin: 1em auto; padding: 0 1em; color: #222; }}
  h1 {{ margin-bottom: .2em; }}
  .meta {{ color: #666; margin-bottom: 1em; }}
  .controls {{ position: sticky; top: 0; background: #fff; padding: .5em 0;
              border-bottom: 1px solid #ddd; z-index: 10;
              display: flex; gap: 1em; align-items: center; }}
  button, input[type=button] {{ font-size: 14px; padding: .3em .8em; cursor: pointer; }}
  table {{ width: 100%; border-collapse: collapse; }}
  th, td {{ padding: 6px 8px; border-bottom: 1px solid #eee; text-align: left;
           vertical-align: middle; }}
  th {{ background: #fafafa; position: sticky; top: 48px; }}
  td.num {{ text-align: right; font-variant-numeric: tabular-nums; font-size: 13px;
           color: #555; }}
  audio {{ width: 220px; vertical-align: middle; }}
  .row.bad {{ background: #fff5f5; }}
  .row.ok {{ background: #f5fff5; }}
  .stem {{ font-family: ui-monospace, Consolas, monospace; font-weight: 600; }}
  .verdict {{ display: flex; gap: .3em; }}
  .verdict label {{ font-size: 12px; cursor: pointer; padding: 2px 6px;
                    border: 1px solid #ccc; border-radius: 4px;
                    user-select: none; }}
  .verdict input {{ display: none; }}
  .verdict input:checked + span {{ background: #333; color: #fff;
                                    border-radius: 3px; padding: 2px 4px; }}
  #summary {{ font-variant-numeric: tabular-nums; }}
  textarea {{ width: 100%; height: 90px; font-family: ui-monospace, Consolas,
              monospace; font-size: 12px; }}
</style>
</head>
<body>
<h1>Audio tail review</h1>
<div class="meta">{count} suspects · sorted by ratio (closest-to-word first) · click trimmed first, then original to compare</div>
<div class="controls">
  <button onclick="markAllOk()">Mark all OK</button>
  <button onclick="exportBad()">Export problematic list</button>
  <span id="summary">0 problematic</span>
</div>
<table>
<thead>
<tr><th>#</th><th>file</th><th>original</th><th>trimmed</th>
    <th class="num">ratio</th><th class="num">pause</th><th class="num">cut@</th>
    <th>verdict</th></tr>
</thead>
<tbody>
{rows}
</tbody>
</table>

<h3>Problematic files (copy this)</h3>
<textarea id="export" readonly></textarea>

<script>
function update() {{
  const bad = [...document.querySelectorAll('input[value=bad]:checked')];
  document.getElementById('summary').textContent =
    bad.length + ' problematic';
  document.querySelectorAll('tr.row').forEach(tr => {{
    tr.classList.remove('bad', 'ok');
    const v = tr.querySelector('input[type=radio]:checked');
    if (v) tr.classList.add(v.value === 'bad' ? 'bad' : 'ok');
  }});
}}
function exportBad() {{
  const names = [...document.querySelectorAll('input[value=bad]:checked')]
    .map(r => r.dataset.stem);
  document.getElementById('export').value = names.join(',');
  document.getElementById('export').select();
}}
function markAllOk() {{
  document.querySelectorAll('input[value=ok]').forEach(r => r.checked = true);
  update();
}}
document.addEventListener('change', e => {{
  if (e.target.matches('input[type=radio]')) update();
}});
</script>
</body>
</html>
"""

ROW_TEMPLATE = """<tr class="row" data-stem="{stem}">
  <td class="num">{idx}</td>
  <td class="stem">{stem}</td>
  <td><audio controls preload="none" src="{stem}.original.mp3"></audio></td>
  <td><audio controls preload="none" src="{stem}.trimmed.mp3"></audio></td>
  <td class="num">{ratio:+.1f} dB</td>
  <td class="num">{pause:.0f} ms</td>
  <td class="num">{cut:.3f} s</td>
  <td class="verdict">
    <label><input type="radio" name="v{idx}" value="ok" data-stem="{stem}"><span>ok</span></label>
    <label><input type="radio" name="v{idx}" value="bad" data-stem="{stem}"><span>bad</span></label>
  </td>
</tr>"""


def write_html_index(out_dir: Path, samples: list[dict]) -> None:
    samples_sorted = sorted(samples,
                            key=lambda r: float(r["tail_ratio_db"]),
                            reverse=True)  # least negative first = closest to word
    rows = "\n".join(
        ROW_TEMPLATE.format(
            idx=i + 1,
            stem=Path(r["path"]).stem,
            ratio=float(r["tail_ratio_db"]),
            pause=float(r["pause_ms"]),
            cut=float(r["cut_at_s"]),
        )
        for i, r in enumerate(samples_sorted)
    )
    html = HTML_TEMPLATE.format(count=len(samples_sorted), rows=rows)
    (out_dir / "index.html").write_text(html, encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("reports", type=Path)
    ap.add_argument("out_dir", type=Path)
    ap.add_argument("--include", default="",
                    help="Comma-separated list of file stems to force-include")
    ap.add_argument("--count", type=int, default=10)
    ap.add_argument("--all-suspects", action="store_true",
                    help="Generate pairs for every suspect in the report")
    args = ap.parse_args()

    reports = json.loads(args.reports.read_text(encoding="utf-8"))
    if args.all_suspects:
        samples = [r for r in reports if r["suspect"]]
    else:
        include = [s.strip() for s in args.include.split(",") if s.strip()]
        samples = pick_samples(reports, args.count, include)

    args.out_dir.mkdir(parents=True, exist_ok=True)

    print(f"{'name':<22} {'ratio':>8} {'pause':>7} {'cut@':>8}")
    print("-" * 50)
    for r in samples:
        src = Path(r["path"])
        stem = src.stem
        original = args.out_dir / f"{stem}.original.mp3"
        trimmed = args.out_dir / f"{stem}.trimmed.mp3"
        shutil.copy2(src, original)
        cut_at = float(r["cut_at_s"])
        trim_file(src, trimmed, cut_at)
        print(f"{stem:<22} {r['tail_ratio_db']:>7}dB "
              f"{r['pause_ms']:>5}ms {cut_at:>7.3f}s")

    write_html_index(args.out_dir, samples)
    print(f"\nwrote {len(samples) * 2} files + index.html to {args.out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
