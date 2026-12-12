# Pending Word Audio Regeneration

The `hebrew` field of these words was corrected in
`flutter_app/assets/learning/input/hebrew_words.json` (2026-12-12), but their
MP3 files in `flutter_app/assets/learning/input/audio/words/` were generated
from the old, incorrect form and may mispronounce the word.

Regenerate them with the Sarah voice (see `docs/audio_generation.md`). The
`--only-word-id` flag can be repeated; `--force` overwrites the existing file.

| word_id | Old Hebrew | New Hebrew | Transcription | Why |
|---|---|---|---|---|
| `word_top625_we` | אָנְחוּ | אֲנַחְנוּ | anachnu | old form was a typo |
| `word_top625_bottom` | תחתית | תַּחְתִּית | tachtit | old form had no niqqud |
| `word_top625_111` | מֵאָה וְאַחַד עֶשְׂרֵה | מֵאָה וְאַחַת עֶשְׂרֵה | meah veachat esere | mixed genders |
| `word_top625_chicken` | בָּשָׂר עוֹף | בְּשַׂר עוֹף | besar of | construct form |
| `word_top625_mean` | רֶשַׁע | רָשָׁע | rasha | noun replaced by adjective |
| `word_top625_reporter` | כָּתַב | כַּתָּב | katav | verb replaced by noun; listen first, sound may already match |

All six in one run:

```powershell
python scripts/generate_word_audio_elevenlabs.py --force --only-word-id word_top625_we --only-word-id word_top625_bottom --only-word-id word_top625_111 --only-word-id word_top625_chicken --only-word-id word_top625_mean --only-word-id word_top625_reporter
```

Delete a row once its audio is regenerated and checked by ear; delete this
file when the table is empty.
