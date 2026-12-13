"""Merge English context translations into contexts/sentences.json.

Usage: python -X utf8 tools/apply_context_translations.py <batch.json>

The batch file is a JSON object mapping context id to English text. Each
translation is written as `translation_en` right after `translation`.
Unknown ids are an error; existing translations are overwritten.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

SENTENCES = (
    Path(__file__).resolve().parents[1]
    / "flutter_app/assets/learning/input/contexts/sentences.json"
)


def main(batch_path: str) -> int:
    batch = json.loads(Path(batch_path).read_text(encoding="utf-8-sig"))
    items = json.loads(SENTENCES.read_text(encoding="utf-8-sig"))
    by_id = {item["id"]: item for item in items}

    unknown = sorted(set(batch) - set(by_id))
    if unknown:
        print("Unknown ids: " + ", ".join(unknown), file=sys.stderr)
        return 1

    for index, item in enumerate(items):
        text = batch.get(item["id"], "").strip()
        if not text:
            continue
        rebuilt = {}
        for key, value in item.items():
            if key == "translation_en":
                continue
            rebuilt[key] = value
            if key == "translation":
                rebuilt["translation_en"] = text
        items[index] = rebuilt

    SENTENCES.write_text(
        json.dumps(items, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
        newline="\n",
    )
    filled = sum(1 for item in items if item.get("translation_en"))
    print(f"Applied {len(batch)} translations; filled {filled}/{len(items)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
