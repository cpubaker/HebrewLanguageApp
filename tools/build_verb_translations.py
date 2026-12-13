"""Build English verb lessons from the Ukrainian source.

Usage:
    python -X utf8 tools/build_verb_translations.py check
    python -X utf8 tools/build_verb_translations.py build <titles.json>

`check` converts every verb in memory and reports lines it cannot map and
transliterations it cannot convert with confidence; nothing is written.
`build` takes {"<file stem>": "English title"} and writes those lessons to
localized/en/verbs/. Headings and person labels are mapped from a fixed
table, the Hebrew is copied, and the Cyrillic transliteration is converted
to Latin with the stress marks kept (х -> kh, г -> h or g by the Hebrew).
"""

import json
import re
import sys
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "flutter_app/assets/learning"
SOURCE = ROOT / "input/verbs"
TARGET = ROOT / "localized/en/verbs"

HEADINGS = {
    "## Інфінітив": "## Infinitive",
    "## Теперішній час": "## Present tense",
    "## Минулий час": "## Past tense",
    "## Майбутній час": "## Future tense",
    "## Наказовий спосіб": "## Imperative",
}
LABELS = {
    "чоловічий рід, однина": "masculine singular",
    "жіночий рід, однина": "feminine singular",
    "чоловічий рід, множина": "masculine plural",
    "жіночий рід, множина": "feminine plural",
    "я (чол.)": "I (m.)",
    "я (жін.)": "I (f.)",
    "я": "I",
    "ти (чол.)": "you (m. sg.)",
    "ти (жін.)": "you (f. sg.)",
    "він": "he",
    "вона": "she",
    "ми": "we",
    "ви (чол./зміш.)": "you (m./mixed pl.)",
    "ви (жін.)": "you (f. pl.)",
    "вони": "they",
    "(ти, чол.)": "(you, m. sg.)",
    "(ти, жін.)": "(you, f. sg.)",
    "(ви)": "(you, pl.)",
}
LETTERS = {
    "а": "a", "б": "b", "в": "v", "д": "d", "е": "e", "є": "ye", "ж": "zh",
    "з": "z", "и": "i", "і": "i", "ї": "yi", "й": "y", "к": "k", "л": "l",
    "м": "m", "н": "n", "о": "o", "п": "p", "р": "r", "с": "s", "т": "t",
    "у": "u", "ф": "f", "х": "kh", "ц": "ts", "ч": "ch", "ш": "sh",
    "щ": "shch", "ь": "", "ю": "yu", "я": "ya", "'": "'",
    "á": "á", "é": "é", "í": "í", "ó": "ó", "ý": "ú",
}
ACUTE = "́"
HEBREW_LETTER = re.compile(r"[א-ת]")
FORM = re.compile(r"^(?P<heb>[^()]*?[א-ת][^()]*?)\s*\((?P<tr>[^()]+)\)\s*$")


def g_letters(hebrew: str) -> list[str]:
    """Ordered ג/ה consonants that are pronounced (final ה without mappiq is silent)."""
    out = []
    for word in hebrew.split():
        letters = [(i, ch) for i, ch in enumerate(word) if HEBREW_LETTER.match(ch)]
        for n, (i, ch) in enumerate(letters):
            if ch == "ג":
                out.append("g")
            elif ch == "ה":
                is_last = n == len(letters) - 1
                marks = word[i + 1 : letters[n + 1][0] if not is_last else len(word)]
                if is_last and "ּ" not in marks:
                    continue
                out.append("h")
    return out


def transliterate(cyr: str, hebrew: str, problems: list[str]) -> str:
    text = unicodedata.normalize("NFC", cyr)
    g_count = text.count("г")
    candidates = g_letters(hebrew)
    if len(candidates) == g_count:
        g_values = candidates
    elif candidates.count("g") == g_count:
        g_values = ["g"] * g_count
    elif "g" not in candidates:
        g_values = ["h"] * g_count
    else:
        problems.append(f"г: {hebrew} ({cyr})")
        g_values = ["h"] * g_count
    out = []
    g_index = 0
    for ch in text:
        if ch == "г":
            out.append(g_values[g_index])
            g_index += 1
        elif ch == ACUTE:
            if not out or not out[-1] or out[-1][-1] not in "aeiou":
                problems.append(f"accent: {cyr}")
                continue
            last = out[-1]
            out[-1] = last[:-1] + unicodedata.normalize("NFC", last[-1] + ACUTE)
        elif ch in LETTERS:
            out.append(LETTERS[ch])
        elif ch in " -/,":
            out.append(ch)
        else:
            problems.append(f"char {ch!r}: {cyr}")
            out.append(ch)
    return unicodedata.normalize("NFC", "".join(out))


def convert(path: Path, title: str, problems: list[str]) -> str:
    lines = path.read_text(encoding="utf-8-sig").splitlines()
    out = []
    for line in lines:
        stripped = line.strip()
        if not stripped:
            out.append("")
        elif stripped.startswith("# "):
            out.append("# " + title)
        elif stripped.startswith("## "):
            if stripped not in HEADINGS:
                problems.append(f"{path.stem}: heading {stripped!r}")
            out.append(HEADINGS.get(stripped, stripped))
        elif stripped.startswith("- "):
            body = stripped[2:]
            label = None
            if ": " in body and not HEBREW_LETTER.search(body.split(": ", 1)[0]):
                label, body = body.split(": ", 1)
                if label not in LABELS:
                    problems.append(f"{path.stem}: label {label!r}")
                label = LABELS.get(label, label)
            match = FORM.match(body)
            if not match:
                problems.append(f"{path.stem}: form {stripped!r}")
                out.append(line)
                continue
            local = []
            latin = transliterate(match["tr"], match["heb"], local)
            problems.extend(f"{path.stem}: {p}" for p in local)
            form = f"{match['heb'].strip()} ({latin})"
            out.append(f"- {label}: {form}" if label else f"- {form}")
        else:
            problems.append(f"{path.stem}: line {stripped!r}")
            out.append(line)
    return "\n".join(out).rstrip("\n") + "\n"


def verb_files() -> list[Path]:
    return sorted(
        (p for p in SOURCE.glob("*.md") if p.name[0].isdigit()),
        key=lambda p: int(p.name.split("_", 1)[0]),
    )


def main() -> None:
    mode = sys.argv[1]
    problems: list[str] = []
    if mode == "check":
        for path in verb_files():
            convert(path, "Title", problems)
        print("\n".join(problems))
        print(f"{len(problems)} problems in {len(verb_files())} verbs")
        return
    titles = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))
    built = {}
    for stem, title in titles.items():
        built[stem] = convert(SOURCE / f"{stem}.md", title, problems)
    if problems:
        raise SystemExit("\n".join(problems))
    TARGET.mkdir(parents=True, exist_ok=True)
    for stem, text in built.items():
        (TARGET / f"{stem}.md").write_text(text, encoding="utf-8", newline="\n")
    print(f"Wrote {len(built)} verbs")


if __name__ == "__main__":
    main()
