"""Check guide lessons against the writing standard in guide/AGENTS.md.

Covers what a script can see: transliteration, stress marks, impossible nikud,
the lesson template, and matching Hebrew examples in both languages. It does not
judge whether a rule or a translation is right.

Usage: python -X utf8 scripts/guide_audit.py
"""

import re
import sys
import unicodedata
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]
LEARNING_ROOT = PROJECT_ROOT / "flutter_app" / "assets" / "learning"
GUIDE_DIR = LEARNING_ROOT / "input" / "guide"
ENGLISH_GUIDE_DIR = LEARNING_ROOT / "localized" / "en" / "guide"

SEPARATOR = " – "
EM_DASH = "\u2014"
STRESS_MARK = "\u0301"
# Latin letters that carry the stress mark in Cyrillic transliterations.
STRESSED_LATIN = "áéíóý"
UKRAINIAN_VOWELS = "аеєиіїоуюя"
HEBREW_WORD_RE = re.compile("[\u0590-\u05ff]+")

SHVA = "\u05b0"
HATAFS = "\u05b1\u05b2\u05b3"
# Dagesh, shin dot and sin dot follow the vowel sign after normalization.
DOTS = "[\u05bc\u05c1\u05c2]*"
IMPOSSIBLE_NIKUD = (
    ("shva before shva", re.compile(f"^[א-ת]{SHVA}{DOTS}[א-ת]{SHVA}{DOTS}[א-ת]")),
    ("shva before hataf", re.compile(f"^[א-ת]{SHVA}{DOTS}[אהחע][{HATAFS}]")),
    ("article before qamats het", re.compile("^ה\u05b7ח\u05b8")),
)

PITFALL_HEADINGS = {"uk": "## Типова помилка", "en": "## Common mistake"}
SUMMARY_HEADINGS = {"uk": "## Коротко", "en": "## In short"}

# Lessons about letters list single signs, which have no translation.
LETTER_LESSONS = {"01_intro_alphabet.md", "02_reading_rules.md", "03_whole_alphabet.md"}
# The whole lesson is a list of common mistakes.
LESSONS_WITHOUT_PITFALL = {"36_typical_mistakes_ukrainians.md"}


def lesson_files(guide_dir: Path = GUIDE_DIR) -> list[Path]:
    return sorted(guide_dir.glob("[0-9]*.md"))


def hebrew_words(text: str) -> list[str]:
    return HEBREW_WORD_RE.findall(unicodedata.normalize("NFC", text))


def _is_hebrew_bullet(line: str) -> bool:
    return line.startswith("- ") and bool(HEBREW_WORD_RE.match(line[2:]))


def example_lines(text: str) -> list[tuple[int, str]]:
    """Hebrew bullets, except notes in the pitfall and summary sections."""
    note_headings = {*PITFALL_HEADINGS.values(), *SUMMARY_HEADINGS.values()}
    examples = []
    in_notes = False
    for number, line in enumerate(text.splitlines(), start=1):
        if line.startswith("## "):
            in_notes = line.strip() in note_headings
        elif not in_notes and _is_hebrew_bullet(line):
            examples.append((number, line))
    return examples


def _split_example(line: str) -> list[str] | None:
    parts = line[2:].split(SEPARATOR, 2)
    return parts if len(parts) == 3 else None


def _stress_problem(word: str) -> str | None:
    plain = word.strip("?!,.:“”()")
    lowered = plain.lower()
    marks = sum(char in STRESSED_LATIN or char == STRESS_MARK for char in lowered)
    vowels = sum(char in UKRAINIAN_VOWELS + STRESSED_LATIN for char in lowered)
    if vowels > 1 and marks != 1:
        return f"'{plain}' needs one stress mark"
    if vowels <= 1 and marks:
        return f"'{plain}' has one syllable, so no stress mark"
    return None


def audit_transliteration(text: str) -> list[str]:
    problems = []
    for number, line in example_lines(text):
        parts = _split_example(line)
        if parts is None:
            continue
        hebrew, translit, _ = parts

        for char in translit.lower():
            if char not in STRESSED_LATIN and "LATIN" in unicodedata.name(char, ""):
                problems.append(f"{number}: Latin letter '{char}' in '{translit}'")
                break
        if ("ג" in hebrew) != ("ґ" in translit.lower()):
            problems.append(f"{number}: ґ must stand for ג only: '{translit}'")
        for word in re.split(r"[\s/-]+", translit):
            problem = _stress_problem(word)
            if problem:
                problems.append(f"{number}: {problem}")
    return problems


def audit_example_parts(text: str) -> list[str]:
    return [
        f"{number}: example needs Hebrew, transliteration and translation"
        for number, line in example_lines(text)
        if _split_example(line) is None
    ]


def audit_nikud(text: str) -> list[str]:
    return [
        f"{number}: {name} in {word}"
        for number, line in enumerate(text.splitlines(), start=1)
        for word in hebrew_words(line)
        for name, pattern in IMPOSSIBLE_NIKUD
        if pattern.search(word)
    ]


def audit_template(
    text: str, language: str, needs_pitfall: bool = True
) -> list[str]:
    headings = [line.strip() for line in text.splitlines() if line.startswith("#")]
    problems = []
    if needs_pitfall and PITFALL_HEADINGS[language] not in headings:
        problems.append(f"no '{PITFALL_HEADINGS[language]}' section")
    if not headings or headings[-1] != SUMMARY_HEADINGS[language]:
        problems.append(f"last section should be '{SUMMARY_HEADINGS[language]}'")
    if EM_DASH in text:
        problems.append("em dash found")
    return problems


def audit_language_parity(ukrainian: str, english: str) -> list[str]:
    def bullets(text: str) -> list[list[str]]:
        return [
            hebrew_words(line) for line in text.splitlines() if _is_hebrew_bullet(line)
        ]

    source, translated = bullets(ukrainian), bullets(english)
    if source == translated:
        return []
    for left, right in zip(source, translated):
        if left != right:
            return [f"Hebrew differs: {' '.join(left)} / {' '.join(right)}"]
    return [f"{len(source)} Hebrew bullets, {len(translated)} in English"]


def audit_guide(
    guide_dir: Path = GUIDE_DIR, english_dir: Path = ENGLISH_GUIDE_DIR
) -> list[str]:
    problems = []
    for path in lesson_files(guide_dir):
        ukrainian = path.read_text(encoding="utf-8")
        english = (english_dir / path.name).read_text(encoding="utf-8")
        pitfall = path.name not in LESSONS_WITHOUT_PITFALL
        found = (
            audit_transliteration(ukrainian)
            + audit_nikud(ukrainian)
            + audit_template(ukrainian, "uk", pitfall)
            + audit_language_parity(ukrainian, english)
        )
        english_found = audit_nikud(english) + audit_template(english, "en", pitfall)
        if path.name not in LETTER_LESSONS:
            found += audit_example_parts(ukrainian)
            english_found += audit_example_parts(english)
        found += [f"en: {item}" for item in english_found]
        problems += [f"{path.name}: {item}" for item in found]
    return problems


def main() -> int:
    problems = audit_guide()
    for problem in problems:
        print(problem)
    print(f"Guide lessons: {len(lesson_files())}, problems: {len(problems)}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
