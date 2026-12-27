# Lesson Exercise Instructions

## Scope
- Short tasks shown after a guide lesson. One JSON file per lesson, named like the lesson file in `../guide/`.
- Both languages live in the same file; Hebrew is written once.
- A lesson without a file simply has no exercises.

## Tasks
- Five tasks per lesson: understand a phrase, choose a form, choose another form, build a phrase, avoid the lesson's common mistake.
- `choose`: two or three `options`, exactly one with `"correct": true`. An option is Hebrew (`text` and `say`) or plain text (`label`). `phrase` is the Hebrew shown above the options; mark a gap with `___`.
- `build`: `tiles` with at most one or two extra words. The answer is `result.text`. List other correct word orders in `also_accepted`.
- `result` is the full correct phrase with pronunciation (`say`) and translation (`meaning`). `why` is one short sentence.

## Rules
- Use only Hebrew words from this lesson or earlier ones in the app order.
- A wrong option must be a mistake people really make. If it contains a form that does not exist, mark it `"not_a_word": true`.
- Do not present normal spoken Hebrew as a mistake.
- If the form depends on gender, the prompt says who speaks or who is addressed.
- Follow the transliteration rules in `../guide/AGENTS.md`.
- After edits, run `python -X utf8 scripts/exercise_audit.py`; the Python tests run the same checks.
