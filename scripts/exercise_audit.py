"""Check lesson exercises against exercises/AGENTS.md.

Covers what a script can see: task shape, one correct answer, both languages,
and Hebrew words already taught. It does not judge whether a phrase is natural
or whether a wrong option is really wrong.

Usage: python -X utf8 scripts/exercise_audit.py
"""

import json
import re
import sys
import unicodedata
from collections import Counter
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT_ROOT))

from scripts.guide_audit import audit_transliteration  # noqa: E402

INPUT_ROOT = PROJECT_ROOT / "flutter_app" / "assets" / "learning" / "input"
EXERCISES_DIR = INPUT_ROOT / "exercises"
GUIDE_DIR = INPUT_ROOT / "guide"
METADATA_PATH = INPUT_ROOT / "guide_metadata.json"
LANGUAGES = ("uk", "en")
HEBREW_WORD_RE = re.compile("[\u05b0-\u05bd\u05bf\u05c1\u05c2\u05c7\u05d0-\u05ea]+")
EM_DASH = "\u2014"


def normalize(text: str) -> str:
    return unicodedata.normalize("NFC", text)


def words(text: str) -> list[str]:
    return HEBREW_WORD_RE.findall(normalize(text))


def words_known_by(lesson_name: str) -> set[str]:
    """Hebrew words from this lesson and all lessons before it in the app."""
    lessons = json.loads(METADATA_PATH.read_text(encoding="utf-8-sig"))["lessons"]
    limit = lessons[lesson_name]["order"]
    known: set[str] = set()
    for name, entry in lessons.items():
        if entry["order"] <= limit:
            known.update(words((GUIDE_DIR / name).read_text(encoding="utf-8")))
    return known


def audit_task(task: dict, known: set[str]) -> list[str]:
    problems: list[str] = []

    def both_languages(value, field: str) -> None:
        if not isinstance(value, dict):
            problems.append(f"{field} is missing")
            return
        for language in LANGUAGES:
            if not str(value.get(language, "")).strip():
                problems.append(f"{field} has no {language} text")

    def phrase(value, field: str) -> None:
        if not isinstance(value, dict) or not value.get("text", "").strip():
            problems.append(f"{field} has no Hebrew text")
            return
        both_languages(value.get("say"), f"{field} pronunciation")
        if not value.get("not_a_word"):
            for word in words(value["text"]):
                if word not in known:
                    problems.append(f"{field} uses a word not taught yet: {word}")
        spoken = value.get("say", {}).get("uk", "")
        line = f"- {value['text']} – {spoken} – x"
        problems.extend(f"{field}: {issue}" for issue in audit_transliteration(line))

    both_languages(task.get("prompt"), "prompt")
    both_languages(task.get("why"), "why")
    result = task.get("result")
    phrase(result, "result")
    result = result if isinstance(result, dict) else {}
    both_languages(result.get("meaning"), "result meaning")
    if "phrase" in task:
        phrase(task["phrase"], "phrase")
    for language in LANGUAGES:
        for word in words(task.get("why", {}).get(language, "")):
            if len(word) > 2 and word not in known:
                problems.append(f"why uses a word not taught yet: {word}")

    if task.get("type") == "choose":
        options = task.get("options", [])
        if not 2 <= len(options) <= 3:
            problems.append("choose needs two or three options")
        if sum(option.get("correct") is True for option in options) != 1:
            problems.append("choose needs exactly one correct option")
        shown = []
        for index, option in enumerate(options, 1):
            if "label" in option:
                both_languages(option["label"], f"option {index}")
                shown.append(str(option["label"]))
            else:
                phrase(option, f"option {index}")
                shown.append(normalize(option.get("text", "")))
                if option.get("correct") and "phrase" in task:
                    filled = task["phrase"]["text"].replace("___", option["text"])
                    if normalize(filled) != normalize(result.get("text", "")):
                        problems.append("the correct option does not give the result")
                elif option.get("correct") and shown[-1] != normalize(
                    result.get("text", "")
                ):
                    problems.append("the correct option differs from the result")
        if len(set(shown)) != len(shown):
            problems.append("two options are the same")
    elif task.get("type") == "build":
        tiles = task.get("tiles", [])
        for index, tile in enumerate(tiles, 1):
            phrase(tile, f"tile {index}")
        available = Counter(normalize(tile.get("text", "")) for tile in tiles)
        for answer in [result.get("text", ""), *task.get("also_accepted", [])]:
            needed = Counter(normalize(answer).split())
            if not needed or needed - available:
                problems.append(f"the tiles cannot make: {answer}")
        extra = len(tiles) - len(result.get("text", "").split())
        if not 0 <= extra <= 2:
            problems.append("build allows at most two extra tiles")
    else:
        problems.append(f"unknown type: {task.get('type')}")

    if EM_DASH in json.dumps(task, ensure_ascii=False):
        problems.append("em dash")
    return problems


def audit_exercises(directory: Path = EXERCISES_DIR) -> list[str]:
    problems: list[str] = []
    for path in sorted(directory.glob("*.json")):
        lesson_name = f"{path.stem}.md"
        if not (GUIDE_DIR / lesson_name).exists():
            problems.append(f"{path.name}: no such lesson")
            continue
        tasks = json.loads(path.read_text(encoding="utf-8")).get("tasks", [])
        if len(tasks) < 5:
            problems.append(f"{path.name}: fewer than five tasks")
        ids = [task.get("id") for task in tasks]
        if None in ids or len(set(ids)) != len(ids):
            problems.append(f"{path.name}: task ids must be present and unique")
        known = words_known_by(lesson_name)
        for task in tasks:
            problems.extend(
                f"{path.name} {task.get('id')}: {problem}"
                for problem in audit_task(task, known)
            )
    return problems


if __name__ == "__main__":
    found = audit_exercises()
    for problem in found:
        print(problem)
    print(f"{len(list(EXERCISES_DIR.glob('*.json')))} files, {len(found)} problems")
    sys.exit(1 if found else 0)
