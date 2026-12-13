"""Coverage report and checks for localized learning content.

Usage: python scripts/localization_report.py [--language en]

The report always exits 0; hard checks live in tests/test_localization.py and
reuse the helpers below.
"""

from __future__ import annotations

import argparse
import json
import re
import unicodedata
from dataclasses import dataclass
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]
LEARNING_ROOT = PROJECT_ROOT / "flutter_app" / "assets" / "learning"
INPUT_ROOT = LEARNING_ROOT / "input"
LOCALIZED_ROOT = LEARNING_ROOT / "localized"
PUBSPEC_PATH = PROJECT_ROOT / "flutter_app" / "pubspec.yaml"

# Areas the app loads through LocalizedLessonDocumentLoader.
LESSON_AREAS = ("guide", "verbs", "reading")
READING_LEVEL_ORDER = (
    "beginner",
    "pre-intermediate",
    "intermediate",
    "upper-intermediate",
    "advanced",
    "proficient",
)

CYRILLIC_RE = re.compile(r"[Ѐ-ӿ]")
HEBREW_RE = re.compile(r"[֐-׿]")
LETTER_RE = re.compile(r"[A-Za-zЀ-ӿ]")
HEADING_RE = re.compile(r"^##+ ", re.MULTILINE)
HTML_BREAK_RE = re.compile(r"<br\s*/?>", re.IGNORECASE)


@dataclass(frozen=True)
class Coverage:
    area: str
    done: int
    total: int

    @property
    def percent(self) -> float:
        return 100.0 * self.done / self.total if self.total else 100.0


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8-sig")


def source_lessons(area_dir: str) -> list[Path]:
    """Numbered lesson files of one directory under input/, without AGENTS.md."""
    directory = INPUT_ROOT / area_dir
    return sorted(
        path
        for path in directory.glob("*.md")
        if path.name != "AGENTS.md"
    )


def lesson_directories() -> list[str]:
    """Relative directories holding lessons, e.g. `guide`, `reading/beginner`."""
    directories: list[str] = []
    for area in LESSON_AREAS:
        root = INPUT_ROOT / area
        subdirectories = sorted(
            (path for path in root.iterdir() if path.is_dir()),
            key=_level_sort_key,
        )
        candidates = [root, *subdirectories]
        for candidate in candidates:
            if source_lessons(candidate.relative_to(INPUT_ROOT).as_posix()):
                directories.append(candidate.relative_to(INPUT_ROOT).as_posix())
    return directories


def localized_files(language: str) -> list[Path]:
    root = LOCALIZED_ROOT / language
    if not root.exists():
        return []
    return sorted(path for path in root.rglob("*") if path.is_file())


def lesson_coverage(language: str) -> list[Coverage]:
    rows: list[Coverage] = []
    for directory in lesson_directories():
        sources = source_lessons(directory)
        done = sum(
            1
            for source in sources
            if (LOCALIZED_ROOT / language / directory / source.name).exists()
        )
        rows.append(Coverage(directory, done, len(sources)))
    return rows


def data_coverage() -> list[Coverage]:
    words = _items(json.loads(read_text(INPUT_ROOT / "hebrew_words.json")))
    sentences = _items(
        json.loads(read_text(INPUT_ROOT / "contexts" / "sentences.json"))
    )
    return [
        Coverage(
            "words: english",
            sum(1 for word in words if str(word.get("english", "")).strip()),
            len(words),
        ),
        Coverage(
            "contexts: translation_en",
            sum(
                1
                for sentence in sentences
                if str(sentence.get("translation_en", "")).strip()
            ),
            len(sentences),
        ),
    ]


def cyrillic_lines(text: str) -> list[tuple[int, str]]:
    return [
        (number, line)
        for number, line in enumerate(text.splitlines(), start=1)
        if CYRILLIC_RE.search(line)
    ]


def hebrew_only_lines(text: str) -> list[str]:
    """Lines made of Hebrew text only, NFC-normalized for comparison.

    In lessons these are the reading passages and Hebrew-only examples, which a
    translation must keep unchanged.
    """
    lines: list[str] = []
    for line in text.splitlines():
        cleaned = HTML_BREAK_RE.sub("", line).strip()
        if HEBREW_RE.search(cleaned) and not LETTER_RE.search(cleaned):
            lines.append(unicodedata.normalize("NFC", cleaned))
    return lines


def heading_count(text: str) -> int:
    return len(HEADING_RE.findall(text))


def registered_asset_directories() -> set[str]:
    directories: set[str] = set()
    for line in read_text(PUBSPEC_PATH).splitlines():
        stripped = line.strip()
        if stripped.startswith("- assets/") and stripped.endswith("/"):
            directories.add(stripped[2:])
    return directories


def _level_sort_key(path: Path) -> tuple[int, str]:
    if path.name in READING_LEVEL_ORDER:
        return (READING_LEVEL_ORDER.index(path.name), path.name)
    return (len(READING_LEVEL_ORDER), path.name)


def _items(payload: object) -> list[dict]:
    if isinstance(payload, list):
        return payload
    if isinstance(payload, dict):
        for value in payload.values():
            if isinstance(value, list):
                return value
    return []


def format_report(language: str) -> str:
    lines = [f"Localization coverage: {language}", ""]
    rows = lesson_coverage(language) + data_coverage()
    width = max(len(row.area) for row in rows)
    for row in rows:
        lines.append(
            f"  {row.area:<{width}}  {row.done:>5} / {row.total:<5}  {row.percent:5.1f}%"
        )

    lesson_rows = lesson_coverage(language)
    done = sum(row.done for row in lesson_rows)
    total = sum(row.total for row in lesson_rows)
    lines.append("")
    lines.append(f"  lessons total: {done} / {total}")
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--language", default="en")
    args = parser.parse_args()
    print(format_report(args.language))


if __name__ == "__main__":
    main()
