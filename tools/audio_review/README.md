# Audio review tools

Local helpers for checking recordings by ear. They only read audio files and
never call paid services. `ffmpeg` must be on `PATH` for the first two scripts,
and `analyze.py` also needs `numpy` from the root `requirements.txt`.

| Script | Purpose |
|---|---|
| `analyze.py` | Finds recordings with a breath after the word |
| `preview.py` | Makes trimmed copies and a page to compare them with the originals |
| `word_check.py` | Makes a page for listening to words and marking bad ones |

Check words re-recorded on the current branch:

```powershell
python tools/audio_review/word_check.py --before origin/main
```

Find breaths in verb recordings and compare trimmed copies:

```powershell
python tools/audio_review/analyze.py flutter_app/assets/learning/input/audio/verbs --json tools/audio_review/preview/verbs.json
python tools/audio_review/preview.py tools/audio_review/preview/verbs.json tools/audio_review/preview --all-suspects
```

Write reports and pages to `preview/`. Git ignores it, because reports contain
paths from your computer.
