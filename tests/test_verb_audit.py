import tempfile
import unittest
from pathlib import Path

from scripts.verb_audit import (
    PROJECT_ROOT,
    VERBS_DIR,
    audit_gimel,
    audit_stress,
    audit_templates,
    audit_transliterations,
    classify_template,
    collect_duplicates,
    iter_verb_files,
    normalize_hebrew,
)


FULL_TEMPLATE_CONTENT = """# Тестовий

## Інфінітив
- לכתוב (lichtov)

## Теперішній час
- כותב (kotev)

## Минулий час
- כתבתי (katavti)

## Майбутній час
- אכתוב (ekhtov)

## Наказовий спосіб
- כתוב (ktov)
"""

COMPACT_TEMPLATE_CONTENT = """# Тестовий

## Інфінітив
- לכתוב (lichtov)

## Часті форми
- כותב

## Короткі приклади
- אני כותב
"""

DUPLICATE_TITLE_LESSON_A = """# Писати

## Інфінітив
- לכתוב (lichtov)
"""

DUPLICATE_TITLE_LESSON_B = """# Писати

## Інфінітив
- לרשום (lirshom)
"""


class VerbLoaderTests(unittest.TestCase):
    def test_iter_verb_files_only_numbered_markdown(self):
        with tempfile.TemporaryDirectory() as raw_dir:
            tmp = Path(raw_dir)
            (tmp / "01_run.md").write_text("# Бігти", encoding="utf-8")
            (tmp / "02_walk.md").write_text("# Іти", encoding="utf-8")
            (tmp / "AGENTS.md").write_text("# rules", encoding="utf-8")
            (tmp / "notes.md").write_text("# nope", encoding="utf-8")

            files = iter_verb_files(tmp)

            self.assertEqual(
                [path.name for path in files],
                ["01_run.md", "02_walk.md"],
            )


class TemplateClassificationTests(unittest.TestCase):
    def test_full_template_is_detected(self):
        self.assertEqual(classify_template(FULL_TEMPLATE_CONTENT), "full")

    def test_compact_template_is_detected(self):
        self.assertEqual(
            classify_template(COMPACT_TEMPLATE_CONTENT), "compact"
        )

    def test_unrecognized_template_falls_back_to_other(self):
        self.assertEqual(classify_template("# Only a title"), "other")

    def test_audit_templates_buckets_files(self):
        with tempfile.TemporaryDirectory() as raw_dir:
            tmp = Path(raw_dir)
            (tmp / "01_full.md").write_text(
                FULL_TEMPLATE_CONTENT, encoding="utf-8"
            )
            (tmp / "02_compact.md").write_text(
                COMPACT_TEMPLATE_CONTENT, encoding="utf-8"
            )
            (tmp / "03_other.md").write_text("# Тільки заголовок", encoding="utf-8")
            (tmp / "04_empty.md").write_text("", encoding="utf-8")

            result = audit_templates(tmp)

            self.assertEqual(result.get("full"), ["01_full.md"])
            self.assertEqual(result.get("compact"), ["02_compact.md"])
            self.assertEqual(result.get("other"), ["03_other.md"])
            self.assertEqual(result.get("empty"), ["04_empty.md"])


class DuplicateDetectionTests(unittest.TestCase):
    def test_duplicate_titles_are_reported(self):
        with tempfile.TemporaryDirectory() as raw_dir:
            tmp = Path(raw_dir)
            (tmp / "01_a.md").write_text(
                DUPLICATE_TITLE_LESSON_A, encoding="utf-8"
            )
            (tmp / "02_b.md").write_text(
                DUPLICATE_TITLE_LESSON_B, encoding="utf-8"
            )

            title_dups, infinitive_dups = collect_duplicates(tmp)

            self.assertEqual(title_dups, {"Писати": ["01_a.md", "02_b.md"]})
            self.assertEqual(infinitive_dups, {})

    def test_normalize_hebrew_strips_parens_and_whitespace(self):
        self.assertEqual(
            normalize_hebrew("  לכתוב   (lichtov)  "), "לכתוב"
        )


class TransliterationAuditTests(unittest.TestCase):
    def test_detects_bom_and_apostrophes(self):
        with tempfile.TemporaryDirectory() as raw_dir:
            tmp = Path(raw_dir)
            (tmp / "01_bom.md").write_bytes(
                "﻿# Чисто".encode("utf-8")
            )
            (tmp / "02_apos.md").write_text(
                "## Інфінітив\n- לכתוב (li'chtov)\n",
                encoding="utf-8",
            )
            (tmp / "03_clean.md").write_text(
                "## Інфінітив\n- לכתוב (lichtov)\n",
                encoding="utf-8",
            )

            result = audit_transliterations(tmp)

            self.assertEqual(result["utf8_bom"], ["01_bom.md"])
            self.assertEqual(result["apostrophe_translits"], ["02_apos.md"])


class GimelAuditTests(unittest.TestCase):
    def test_detects_wrong_letter_for_gimel(self):
        with tempfile.TemporaryDirectory() as raw_dir:
            tmp = Path(raw_dir)
            (tmp / "01_sample.md").write_text(
                "## Інфінітив\n"
                "- לָגוּר (лаґýр)\n"
                "- לָגוּר (лагýр)\n"
                "- לָהוּט (лаґýт)\n",
                encoding="utf-8",
            )

            self.assertEqual(
                audit_gimel(tmp),
                ["01_sample.md: לָגוּר (лагýр)", "01_sample.md: לָהוּט (лаґýт)"],
            )

    def test_lessons_use_one_letter_for_gimel(self):
        self.assertEqual(audit_gimel(VERBS_DIR), [])


class StressAuditTests(unittest.TestCase):
    def test_detects_unmarked_and_suffix_stress(self):
        past = ["הִזְמַנְתִּי (гізмáнті)"] * 4 + [
            "הִזְמִין (гізмíн)",
            "הִזְמִינָה (гізмінá)",
            "הִזְמַנּוּ (гізману)",
            "הִזְמַנְתֶּם (гізмáнтем)",
        ]
        content = "\n".join(
            ["## Інфінітив", "## Теперішній час", "## Минулий час"]
            + [f"- форма: {form}" for form in past]
        )
        with tempfile.TemporaryDirectory() as raw_dir:
            tmp = Path(raw_dir)
            (tmp / "01_invite.md").write_text(content, encoding="utf-8")

            result = audit_stress(tmp)

        self.assertEqual(
            result["stress_on_suffix"], ["01_invite.md: הִזְמִינָה (гізмінá)"]
        )
        self.assertEqual(
            result["missing_or_multiple"],
            ["01_invite.md: הִזְמַנּוּ (гізману)"],
        )
        self.assertEqual(
            result["you_plural_not_final"],
            ["01_invite.md: הִזְמַנְתֶּם (гізмáнтем)"],
        )

    def test_detects_spoken_qamats_in_you_plural(self):
        past = ["שָׁכַחְתִּי (шахáхті)"] * 4 + [
            "שָׁכַח (шахáх)",
            "שָׁכְחָה (шаххá)",
            "שָׁכַחְנוּ (шахáхну)",
            "שָׁכַחְתֶּם (шахахтéм)",
            "שְׁכַחְתֶּן (шхахтéн)",
        ]
        content = "\n".join(
            ["## Інфінітив", "## Теперішній час", "## Минулий час"]
            + [f"- форма: {form}" for form in past]
        )
        with tempfile.TemporaryDirectory() as raw_dir:
            tmp = Path(raw_dir)
            (tmp / "01_forget.md").write_text(content, encoding="utf-8")

            result = audit_stress(tmp)

        self.assertEqual(
            result["you_plural_spoken_qamats"],
            ["01_forget.md: שָׁכַחְתֶּם (шахахтéм)"],
        )

    def test_lessons_have_valid_stress(self):
        english = PROJECT_ROOT.joinpath(
            "flutter_app", "assets", "learning", "localized", "en", "verbs"
        )
        for verbs_dir in (VERBS_DIR, english):
            with self.subTest(verbs_dir=verbs_dir):
                for label, cases in audit_stress(verbs_dir).items():
                    self.assertEqual(cases, [], label)


if __name__ == "__main__":
    unittest.main()
