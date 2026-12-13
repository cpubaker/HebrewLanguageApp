import json
import unittest
from pathlib import Path

from scripts.localization_report import (
    INPUT_ROOT,
    LOCALIZED_ROOT,
    cyrillic_lines,
    data_coverage,
    heading_count,
    hebrew_only_lines,
    localized_files,
    read_text,
    registered_asset_directories,
)

LANGUAGE = "en"

# English lessons known to be shorter than their Ukrainian source. Tracked in
# docs/english_translation_status.md; remove an entry once the lesson is
# translated in full, and do not add new ones.
CONDENSED_LESSONS = {
    "guide/42_extended_numbers_and_ordinals.md",
    "guide/43_extended_prepositions_space_time.md",
    "guide/44_adverbs_and_particles.md",
    "guide/45_construct_state_advanced.md",
    "guide/46_being_existence_beyond_present.md",
}


def _relative(path: Path) -> str:
    return path.relative_to(LOCALIZED_ROOT / LANGUAGE).as_posix()


class EnglishLocalizationTests(unittest.TestCase):
    def setUp(self):
        self.files = localized_files(LANGUAGE)

    def test_every_localized_file_has_a_source(self):
        orphans = [
            _relative(path)
            for path in self.files
            if not (INPUT_ROOT / _relative(path)).exists()
        ]

        self.assertEqual(orphans, [], "Localized files without a Ukrainian source")

    def test_localized_files_have_no_cyrillic(self):
        problems = [
            f"{_relative(path)}:{number}: {line.strip()[:80]}"
            for path in self.files
            for number, line in cyrillic_lines(read_text(path))
        ]

        self.assertEqual(problems, [], "Cyrillic text in English lessons")

    def test_localized_lessons_keep_hebrew_text(self):
        mismatches = [
            _relative(path)
            for path in self.files
            if _relative(path) not in CONDENSED_LESSONS
            and hebrew_only_lines(read_text(path))
            != hebrew_only_lines(read_text(INPUT_ROOT / _relative(path)))
        ]

        self.assertEqual(
            mismatches, [], "Hebrew-only lines differ from the Ukrainian source"
        )

    def test_localized_lessons_keep_section_structure(self):
        mismatches = [
            f"{_relative(path)}: {heading_count(read_text(path))} vs "
            f"{heading_count(read_text(INPUT_ROOT / _relative(path)))}"
            for path in self.files
            if _relative(path) not in CONDENSED_LESSONS
            and heading_count(read_text(path))
            != heading_count(read_text(INPUT_ROOT / _relative(path)))
        ]

        self.assertEqual(mismatches, [], "Section count differs from the source")

    def test_condensed_lessons_list_is_current(self):
        stale = [
            relative
            for relative in sorted(CONDENSED_LESSONS)
            if heading_count(read_text(LOCALIZED_ROOT / LANGUAGE / relative))
            == heading_count(read_text(INPUT_ROOT / relative))
        ]

        self.assertEqual(stale, [], "Remove these from CONDENSED_LESSONS")

    def test_localized_directories_are_registered_in_pubspec(self):
        registered = registered_asset_directories()
        directories = sorted(
            {
                f"assets/learning/localized/{LANGUAGE}/"
                f"{path.parent.relative_to(LOCALIZED_ROOT / LANGUAGE).as_posix()}/"
                for path in self.files
                if path.suffix == ".md"
            }
        )

        missing = [directory for directory in directories if directory not in registered]
        self.assertEqual(missing, [], "Add these folders to flutter_app/pubspec.yaml")

    def test_english_data_fields_have_no_cyrillic(self):
        words = json.loads(read_text(INPUT_ROOT / "hebrew_words.json"))
        sentences = json.loads(read_text(INPUT_ROOT / "contexts" / "sentences.json"))
        words = words if isinstance(words, list) else next(
            value for value in words.values() if isinstance(value, list)
        )
        sentences = sentences if isinstance(sentences, list) else next(
            value for value in sentences.values() if isinstance(value, list)
        )

        problems = [
            f"word {word.get('word_id')}: {word.get('english')}"
            for word in words
            if cyrillic_lines(str(word.get("english", "")))
        ] + [
            f"context {sentence.get('id')}: {sentence.get('translation_en')}"
            for sentence in sentences
            if cyrillic_lines(str(sentence.get("translation_en", "")))
        ]

        self.assertEqual(problems, [], "Cyrillic text in English data fields")

    def test_guide_metadata_has_english_aliases(self):
        metadata = json.loads(read_text(INPUT_ROOT / "guide_metadata.json"))
        problems = []
        for filename, lesson in metadata["lessons"].items():
            aliases = lesson.get("aliases_en") or []
            if not aliases:
                problems.append(f"{filename}: no aliases_en")
            for value in [*aliases, lesson.get("title_en", "")]:
                if cyrillic_lines(str(value)):
                    problems.append(f"{filename}: Cyrillic in {value}")
            if lesson.get("title") and not lesson.get("title_en"):
                problems.append(f"{filename}: title without title_en")

        self.assertEqual(problems, [], "English guide metadata")

    def test_data_coverage_counts_are_consistent(self):
        for row in data_coverage():
            self.assertLessEqual(row.done, row.total, row.area)


if __name__ == "__main__":
    unittest.main()
