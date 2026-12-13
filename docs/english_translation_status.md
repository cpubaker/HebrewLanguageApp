# English translation status

Working log for the English localization of the app. Update this file at the end
of every chunk: mark what is done, note decisions, and pick the next chunk.

Base mechanism: `LocalizedLessonDocumentLoader` reads
`flutter_app/assets/learning/localized/<lang>/...` and silently falls back to the
Ukrainian source in `assets/learning/input/...` when a file is missing.

## Decisions

- Spelling: British (matches existing readings: `organise`, `labelled`).
- Word glosses: `hebrew_words.json` field `english` (already filled for all words).
- Context sentences: new optional field `translation_en` in
  `contexts/sentences.json`; `translation` stays Ukrainian. Missing English
  falls back to Ukrainian.
- Verb lessons in English use Latin transliteration (style of the `transcription`
  field in `hebrew_words.json`), not the Cyrillic one from the Ukrainian files.

## Done

- [x] UI strings: `app_en.arb` 326/326 keys.
- [x] Guide: 79/79 (42-46 retranslated in full, A7).
- [x] Reading beginner: 100/100.
- [x] Reading pre-intermediate: 100/100.
- [x] Reading intermediate: 100/100.
- [x] Reading upper-intermediate: 100/100.
- [x] Reading advanced: 100/100.
- [x] Reading proficient: 2/2.
- [x] Context sentences: 1524/1524 (B1-B10).
- [x] Verbs: 534/534 (D1-D6).

## Checking progress

- Coverage report: `python -X utf8 scripts/localization_report.py` (also runs in
  `scripts/validate.ps1 content`).
- Hard checks in `tests/test_localization.py`: every English file has a source,
  no Cyrillic, Hebrew-only lines and section count match the source, folders
  registered in `pubspec.yaml`, no Cyrillic in `english` / `translation_en`.

## Chunks

Status: `todo`, `doing`, `done`.

### A. Code

| # | Chunk | Status |
|---|---|---|
| A1 | Word glosses follow locale (`LearningWord.translationFor`) in words, flashcards, repetition, sprint, writing, word of the day, AI practice screen | done |
| A2 | Context sentences read `translation_en` and follow locale (code only; content is batch B) | done |
| A3 | AI services send `target_language` from locale; backend prompts and parsing language-neutral (`backend/ai_api/openai_client.py`, `content.py`) | done |
| A4 | Validation: coverage report for `localized/en`, no Cyrillic in English files (`scripts/validate.ps1 content`) | done |
| A5 | Guide metadata: English title for `01_intro_alphabet.md`, English aliases for search | done |
| A6 | Register new `localized/en/reading/<level>/` and `localized/en/verbs/` folders in `pubspec.yaml` as they appear (enforced by `tests/test_localization.py`) | ongoing |
| A7 | Retranslate condensed guide lessons 42-46 in full (English has 3-9 sections vs 9-15 in the source); then drop them from `CONDENSED_LESSONS` in `tests/test_localization.py` | done |

### B. Context sentences (`translation_en`, 1524 total)

Batches of about 150 sentences in file order. Write a JSON object
`{id: English}` and merge it with
`python -X utf8 tools/apply_context_translations.py <batch.json>`.
Translate from the Hebrew (the Ukrainian is a cross-check), British spelling,
keep the sentence-final punctuation.

| Batch | Range | Status |
|---|---|---|
| B1 | 1-150 | done |
| B2 | 151-300 | done |
| B3 | 301-450 | done |
| B4 | 451-600 | done |
| B5 | 601-750 | done |
| B6 | 751-900 | done |
| B7 | 901-1050 | done |
| B8 | 1051-1200 | done |
| B9 | 1201-1350 | done |
| B10 | 1351-1524 | done |

### C. Reading (done)

Only the title, the section headings and the glosses of the word lists are
translated; the Hebrew text is copied as is. Write a batch JSON
`{"<level>/<file>.md": {"title": ..., "items": [gloss, ...]}}` and build the
English files with `python -X utf8 tools/apply_reading_translations.py <file>`.
Chunks of about 23 lessons: C1 pre-intermediate 32-54, C2 55-77, C3 78-100,
then the next levels in the same steps.

| Level | Done | Total |
|---|---|---|
| beginner | 100 | 100 |
| pre-intermediate | 100 | 100 |
| intermediate | 100 | 100 |
| upper-intermediate | 100 | 100 |
| advanced | 100 | 100 |
| proficient | 2 | 2 |

### D. Verbs (534 lessons, done)

`tools/build_verb_translations.py` builds the English lessons: headings and
person labels come from a fixed table, the Hebrew is copied, and the Cyrillic
transliteration is converted to Latin with the stress marks kept (`х` -> `kh`,
`г` -> `h` or `g` by the Hebrew letter, `ь` dropped). Only the title is
translated by hand: write `{"<file stem>": "To ..."}` and run
`python -X utf8 tools/build_verb_translations.py build <file>`.
`... check` converts all verbs in memory and lists anything it cannot map.

| # | Range | Status |
|---|---|---|
| D1 | 1-50 (pilot) | done |
| D2 | 51-150 | done |
| D3 | 151-250 | done |
| D4 | 251-350 | done |
| D5 | 351-450 | done |
| D6 | 451-534 | done |

## Log

- 2026-12-13: audit done, status file created.
- 2026-12-13: A1 and A2 done. `translationFor(languageCode)` on `LearningWord`
  and `LearningContext`; sprint session takes `languageCode`; word list sorts by
  the gloss of the current locale and still finds Ukrainian. Not changed on
  purpose: AI services still send Ukrainian glosses (that is A3), repetition
  queue tie-break still sorts by Ukrainian.
  Next: A3 or A4, then B1.
- 2026-12-13: A3 done. Backend accepts `target_language` `uk` or `en` (anything
  else is a 400), prompts name the language, schema field is `translation`;
  responses keep `ukrainian` only for Ukrainian requests (older app builds).
  App sends the locale; AI contexts for English go to `translationEn`, the
  cache keeps both languages per word and regenerates a word when it has no
  context in the current language. Practice text cache key gets `|en` suffix,
  Ukrainian keys unchanged. Known edge: after switching language mid-session,
  contexts already merged into the open bundle stay until the bundle reloads.
  Next: A4, then B1.
- 2026-12-13: A4 done. Found guide lessons 42-46 condensed in English, added
  as A7; they are the only allowed exceptions in the structure checks.
  Next: B1 (or A7).
- 2026-12-13: A5 done. `guide_metadata.json` lessons have `aliases_en` (merged
  with Ukrainian aliases for search and topic links) and `title_en` where a
  `title` exists; the guide list uses it before the document loads. Also put
  English titles of guide 76-79 into sentence case like the rest.
  Next: A7.
- 2026-12-13: A7 done. Guide 42-46 translated in full; every section and all
  Hebrew from the source kept; `CONDENSED_LESSONS` is now empty.
  Noticed in the Ukrainian source of guide 42 (not fixed, out of scope):
  Cyrillic transliteration `шалош меот` / `теша меот` for שְׁלוֹשׁ מֵאוֹת /
  תְּשַׁע מֵאוֹת (should be `шлош меот` / `тша меот`) and `махберот` for
  מַחְבָּרוֹת (`махбарот`). The English version uses the correct forms.
  All A chunks done. Next: B1.
- 2026-12-13: Fixed the Ukrainian source transliteration noted above:
  `шлош есре`, `шлош меот`, `тша меот` in guide 42, and `махбарот` in guide
  16, 42 and 43. Standalone `шалош` / `теша` (שָׁלוֹשׁ, תֵּשַׁע) are correct and stay.
  Next: B1.
- 2026-12-13: B1 done (contexts 1-150, 150/1524 filled). Added
  `tools/apply_context_translations.py`. Next: B2.
- 2026-12-13: B2 done (contexts 151-300, 300/1524 filled). Next: B3.
- 2026-12-13: B3 done (contexts 301-450, 450/1524 filled). Next: B4.
- 2026-12-13: B4 done (contexts 451-600, 600/1524 filled). Next: B5.
- 2026-12-13: B5 done (contexts 601-750, 750/1524 filled). Next: B6.
- 2026-12-13: Rewrote two Hebrew source contexts: `ctx_safety_auto_01` now
  contains בְּטִיחוּת, `ctx_title_auto_01` no longer duplicates the headline
  sentence (the word card keeps כּוֹתֶר). Next: B6.
- 2026-12-13: B6 done (contexts 751-900, 900/1524 filled). Next: B7.
- 2026-12-13: B7 done (contexts 901-1050, 1050/1524 filled). Next: B8.
- 2026-12-13: Rewrote `ctx_unknown_8_auto_01` (IDF) into a meaningful sentence; the
  card `word_unknown_26` (תֹּף מִרְיָם) had the English gloss "drum", now
  "tambourine, hand drum" to match its Ukrainian "бубон". Next: B8.
- 2026-12-13: B8 done (contexts 1051-1200, 1200/1524 filled). Found card glosses
  that do not match the word: `word_unknown_121` שַׁלֶּכֶת "November" (means
  autumn leaf fall), `word_unknown_124` גּוּפִיָּה "T-shirt" (a vest), and
  `word_unknown_66` חֲלִילִית "flute" (a recorder); context
  `ctx_unknown_108_auto_01` has the typo "המזגתי". Next: B9.
- 2026-12-13: Fixed those card glosses ("autumn leaf fall", "vest, tank top",
  "recorder") and the typo (now "מזגתי"). Next: B9.
- 2026-12-13: B9 done (contexts 1201-1350, 1350/1524 filled). Next: B10.
- 2026-12-13: B10 done (contexts 1351-1524, 1524/1524 filled). Section B is
  complete. Next: C (reading, pre-intermediate 32-100).
- 2026-12-13: C1 done (pre-intermediate 32-54, 54/100). Added
  `tools/apply_reading_translations.py`. Next: C2 (pre-intermediate 55-77).
- 2026-12-13: C2 done (pre-intermediate 55-77, 77/100). Next: C3 (78-100).
- 2026-12-13: C3 done (pre-intermediate 78-100, 100/100). Fixed the source
  list item `הקרנה ערב` to `הקרנת ערב` in lesson 81. Next: C4 (intermediate 1-23,
  register its folder in `pubspec.yaml`).
- 2026-12-13: C4 done (intermediate 1-23, 23/100); registered
  `localized/en/reading/intermediate/` in `pubspec.yaml`. Next: C5 (intermediate 24-46).
- 2026-12-13: C5 done (intermediate 24-46, 46/100). Next: C6 (intermediate 47-69).
- 2026-12-13: Fixed the Ukrainian gloss in intermediate 29: `לְהַכִּיר אֶחָד אֶת
  הַשֵּׁנִי` is now "знайомитися одне з одним" (was "впізнавати одне одного").
- 2026-12-13: C6 done (intermediate 47-69, 69/100). Next: C7 (intermediate 70-100).
- 2026-12-13: C7 done (intermediate 70-100, 100/100). Fixed the Ukrainian
  gloss `далекая гора` to `далека гора` in intermediate 99. Next: C8
  (upper-intermediate 1-23, register its folder in `pubspec.yaml`).
- 2026-12-13: C8 done (upper-intermediate 1-23, 23/100); registered
  `localized/en/reading/upper-intermediate/` in `pubspec.yaml`. Next: C9
  (upper-intermediate 24-46).
- 2026-12-13: C9 done (upper-intermediate 24-46, 46/100). Next: C10
  (upper-intermediate 47-69).
- 2026-12-13: C10 done (upper-intermediate 47-69, 69/100). Next: C11
  (upper-intermediate 70-100).
- 2026-12-13: C11 done (upper-intermediate 70-100, 100/100). Fixed Ukrainian
  glosses: `коротка перепочинок` to `короткий перепочинок` (79) and the
  English `close reading` to `уважне читання` (98). Next: C12 (advanced 1-23,
  register its folder in `pubspec.yaml`).
- 2026-12-13: C12 done (advanced 1-23, 23/100); registered
  `localized/en/reading/advanced/` in `pubspec.yaml`. Fixed the Ukrainian gloss
  `спокій на напруга` to `спокій на напругу` (13). Known: advanced 60 has a Latin
  `i` in `грiти`. Next: C13 (advanced 24-46).
- 2026-12-13: C13 done (advanced 24-46, 46/100). Fixed Ukrainian glosses:
  `тихе спільне` to `тиха спільність` (37), `простий мил` to `просте мило` (44).
  Next: C14 (advanced 47-69).
- 2026-12-13: C14 done (advanced 47-69, 69/100). Fixed Ukrainian glosses: the
  Latin `i` in `гріти` (60) and `дерев'яна сарайка` to `дерев'яний сарай` (51).
  Next: C15 (advanced 70-100 and proficient 1-2).
- 2026-12-13: C15 done (advanced 70-100, proficient 1-2); registered
  `localized/en/reading/proficient/` in `pubspec.yaml`. Section C is complete.
  Fixed Ukrainian glosses: `тиха мережа речей` to `маленька мережа речей` (87),
  `тканинний екран` to `тканинний навіс` (99). Next: D (verbs), settle the
  Latin transliteration scheme first.
- 2026-12-13: D1 done (verbs 1-50). Added `tools/build_verb_translations.py`;
  scheme agreed: `kh`, stress marks kept. Registered `localized/en/verbs/` in
  `pubspec.yaml`. Fixed Ukrainian transliteration slips found by the check:
  Latin `h` (33), Hebrew letters inside the Cyrillic (389), `ъ` (506), `гг` (508),
  `э` (509), and the missing `га` in `легагíа` (42). Next: D2 (51-150).
- 2026-12-13: D2 done (verbs 51-150, 150/534). Next: D3 (151-250).
- 2026-12-13: D3 done (verbs 151-250, 250/534). Fixed the Ukrainian title of 237
  (`вишивати гачком` to `в'язати гачком`). Next: D4 (251-350).
- 2026-12-13: D4 done (verbs 251-350 except 293 and 301, 348/534). Held back:
  293 `drill` is titled `Свердлити` but conjugates לְקַדֵּד (to encode);
  301 `abandon` conjugates לִפְחֹד (to be afraid), close to 108 `fear`. Both have
  audio named after the slug; waiting for a decision. Next: D5 (351-450).
- 2026-12-13: Rewrote the Hebrew of 293 `drill` to לִקְדֹּחַ and of 301 `abandon`
  to לִנְטֹשׁ (title `Покидати; кидати`), then translated both (350/534).
  Their audio `drill.mp3` and `abandon.mp3` still needs a listen. Next: D5.
- 2026-12-13: D5 done (verbs 351-450, 450/534). Noticed duplicate verbs (not
  changed): 370 `count_numbers` repeats 116 `count` (לִסְפֹּר), 361 `swap` repeats
  158 `replace` (לְהַחֲלִיף). Next: D6 (451-534).
- 2026-12-13: D6 done (verbs 451-534, 534/534). Section D and the whole
  translation plan are complete. Fixed Ukrainian titles: 494 `Забезпечувати
  виконання` (was `Запроваджувати примус`), 534 `Приймати душ` (was `Митися душем`).
  Open: listen to `drill.mp3` and `abandon.mp3`; decide on duplicate verbs 361/158
  and 370/116 (resolved below).
- 2026-12-13: Replaced the duplicate verbs (decision: keep the IDs, conjugate a
  new verb): 361 `swap` now conjugates לְהִתְחַלֵּף (`Мінятися; чергуватися`,
  "To swap; to take turns"), 370 `count_numbers` now conjugates לִמְנוֹת
  (`Лічити; налічувати`, "To count; to number"). Their audio `swap.mp3` and
  `count_numbers.mp3` needs re-recording.
