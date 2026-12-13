"""Build English reading lessons from the Ukrainian source plus a batch file.

Usage: python -X utf8 tools/apply_reading_translations.py <batch.json>

The batch maps a lesson path relative to the reading folder (for example
"pre-intermediate/32_campus_library_hours.md") to
{"title": "...", "items": ["gloss", ...]}. The Hebrew text is copied as is;
the title, the section headings and the gloss of every "- hebrew - gloss"
list item are replaced, in order. The item count must match the source.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "flutter_app/assets/learning"
SOURCE = ROOT / "input/reading"
TARGET = ROOT / "localized/en/reading"
HEADINGS = {
    "## Основні слова": "## Key words",
    "## Нові дієслова": "## New verbs",
    "## Базові дієслова": "## Basic verbs",
}


def build(relative: str, entry: dict) -> str:
    lines = (SOURCE / relative).read_text(encoding="utf-8-sig").splitlines()
    items = list(entry["items"])
    out = []
    for line in lines:
        if line.startswith("# "):
            out.append("# " + entry["title"].strip())
        elif line.startswith("## "):
            if line.strip() not in HEADINGS:
                raise SystemExit(f"{relative}: unknown heading {line!r}")
            out.append(HEADINGS[line.strip()])
        elif line.startswith("- ") and " - " in line[2:]:
            if not items:
                raise SystemExit(f"{relative}: too few items")
            hebrew = line[2:].split(" - ", 1)[0]
            out.append(f"- {hebrew} - {items.pop(0).strip()}")
        else:
            out.append(line)
    if items:
        raise SystemExit(f"{relative}: {len(items)} items left over")
    return "\n".join(out).rstrip("\n") + "\n"


def main() -> None:
    batch = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    built = {relative: build(relative, entry) for relative, entry in batch.items()}
    for relative, text in built.items():
        path = TARGET / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8", newline="\n")
    print(f"Wrote {len(built)} lessons")


if __name__ == "__main__":
    main()
