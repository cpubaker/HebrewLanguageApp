import tempfile
import unittest
from pathlib import Path

from scripts.guide_audit import (
    audit_example_parts,
    audit_guide,
    audit_language_parity,
    audit_nikud,
    audit_template,
    audit_transliteration,
    lesson_files,
)


class GuideLessonsTests(unittest.TestCase):
    def test_lessons_follow_the_standard(self):
        self.assertGreater(len(lesson_files()), 0)
        self.assertEqual(audit_guide(), [])


class GuideAuditRuleTests(unittest.TestCase):
    def test_accepts_a_correct_example(self):
        line = "- הַבַּיִת הַגָּדוֹל – га-бáїт га-ґадóль – великий дім"

        self.assertEqual(audit_transliteration(line), [])
        self.assertEqual(audit_nikud(line), [])
        self.assertEqual(audit_example_parts(line), [])

    def test_detects_transliteration_problems(self):
        cases = {
            "latin letter": "- קָטָן – kатáн – малий",
            "gimel without its letter": "- גַּן – ган – сад",
            "its letter without gimel": "- הַר – ґар – гора",
            "missing stress": "- סֵפֶר – сефер – книга",
            "two stresses": "- סֵפֶר – сéфéр – книга",
            "stress on one syllable": "- יָד – я́д – рука",
        }
        for name, line in cases.items():
            with self.subTest(name):
                self.assertEqual(len(audit_transliteration(line)), 1)

    def test_detects_impossible_nikud(self):
        for word in ("בְּשְׁאֵלָה", "בְּעֲדִינוּת", "הַחָדָשׁ"):
            with self.subTest(word):
                self.assertEqual(len(audit_nikud(f"- {word}")), 1)

        for word in ("בִּשְׁאֵלָה", "בַּעֲדִינוּת", "הֶחָדָשׁ", "תִּכְתְּבוּ", "כָּתַבְתְּ"):
            with self.subTest(word):
                self.assertEqual(audit_nikud(f"- {word}"), [])

    def test_detects_incomplete_example(self):
        self.assertEqual(len(audit_example_parts("- סֵפֶר – книга")), 1)

    def test_ignores_notes_in_pitfall_and_summary(self):
        text = "## Типова помилка\n\n- סֵפֶר – книга\n\n## Коротко\n\n- גַּן – сад"

        self.assertEqual(audit_example_parts(text), [])
        self.assertEqual(audit_transliteration(text), [])

    def test_detects_template_problems(self):
        good = "# Урок\n\n## Типова помилка\n\n## Коротко\n"

        self.assertEqual(audit_template(good, "uk"), [])
        self.assertEqual(len(audit_template("# Урок\n\n## Коротко\n", "uk")), 1)
        self.assertEqual(len(audit_template(good + "\n## Ще\n", "uk")), 1)
        self.assertEqual(len(audit_template(good + "\u2014", "uk")), 1)

    def test_detects_language_mismatch(self):
        ukrainian = "- סֵפֶר – сéфер – книга"

        self.assertEqual(
            audit_language_parity(ukrainian, "- סֵפֶר – séfer – a book"), []
        )
        self.assertEqual(
            len(audit_language_parity(ukrainian, "- יֶלֶד – yéled – a boy")), 1
        )
        self.assertEqual(len(audit_language_parity(ukrainian, "")), 1)

    def test_audit_guide_names_the_lesson(self):
        with tempfile.TemporaryDirectory() as temp:
            source, english = Path(temp, "uk"), Path(temp, "en")
            for folder in (source, english):
                folder.mkdir()
                (folder / "90_sample.md").write_text("# Sample\n", encoding="utf-8")

            problems = audit_guide(source, english)

        self.assertTrue(problems)
        self.assertTrue(all(p.startswith("90_sample.md: ") for p in problems))


if __name__ == "__main__":
    unittest.main()
