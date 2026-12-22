"""Build one HTML page for checking word recordings by ear.

The page plays each recording, shows how the word should sound, and collects
the words you mark as bad. Marks are kept in the browser. If a recording
differs from the git version given in --before, the old one can be played too.

Usage (from any folder):
    python tools/audio_review/word_check.py --before origin/main
    python tools/audio_review/word_check.py --only-word-id word_tip --only-word-id word_pan
    python tools/audio_review/word_check.py --before HEAD~1 --first word_tip

Without --only-word-id the page has every word whose recording changed since
--before. Open the result in Chrome: the app's built-in browser may be silent.
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import html
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
INPUT_DIR = ROOT / "flutter_app" / "assets" / "learning" / "input"
AUDIO_DIR = "flutter_app/assets/learning/input/audio/words"
DEFAULT_OUTPUT = Path(__file__).resolve().parent / "preview" / "word_check.html"

CSS = """
:root{color-scheme:light dark}
body{font:16px system-ui,sans-serif;max-width:680px;margin:0 auto;padding:16px 16px 170px}
ol{list-style:none;padding:0}
li{display:grid;grid-template-columns:48px 1fr auto;gap:12px;align-items:center;padding:8px;border-bottom:1px solid #8884}
li.on{background:#2a9d8f33}
li div{display:flex;flex-wrap:wrap;gap:4px 12px;align-items:center}
b{font-size:22px}
.t{font-weight:600}
small{flex-basis:100%;opacity:.75}
button{font-size:16px;min-height:44px;padding:0 14px}
.p{width:48px;padding:0}
.old{font-size:14px;min-height:36px}
label{white-space:nowrap;padding:12px 0}
#bar{position:fixed;bottom:0;left:0;right:0;padding:12px 16px;background:Canvas;border-top:1px solid #8886}
#bar textarea{width:100%;box-sizing:border-box;margin-top:8px}
"""

JS = """
const L=[...document.querySelectorAll('li')],A=new Audio(),K='word-audio-check',O=document.getElementById('o');let q=[],timer,btn=null;
function reset(){clearTimeout(timer);A.pause();q=[];if(btn)btn.textContent=btn.dataset.t;btn=null;L.forEach(l=>l.classList.remove('on'))}
function play(b){L.forEach(l=>l.classList.remove('on'));const l=b.closest('li');l.classList.add('on');if(btn)l.scrollIntoView({block:'center'});A.src=b.dataset.src;A.play()}
A.onended=()=>{q.length?timer=setTimeout(()=>play(q.shift()),900):reset()};
document.querySelectorAll('li button').forEach(b=>b.onclick=()=>{reset();play(b)});
document.querySelectorAll('#bar button').forEach(b=>{b.dataset.t=b.textContent;b.onclick=()=>{const same=btn===b;reset();if(same)return;btn=b;b.textContent='Зупинити';q=L.slice(0,b.id==='m'?FIRST:L.length).map(l=>l.querySelector('.p'));play(q.shift())}});
// Marks of words from other pages stay saved, so change only the clicked one.
const saved=new Set(JSON.parse(localStorage.getItem(K)||'[]'));
function upd(){O.value=L.filter(l=>l.querySelector('input').checked).map(l=>l.querySelector('.t').textContent+' ('+l.dataset.id+')').join(', ')}
L.forEach(l=>{const c=l.querySelector('input'),k=l.dataset.mark;c.checked=saved.has(k);c.onchange=()=>{c.checked?saved.add(k):saved.delete(k);localStorage.setItem(K,JSON.stringify([...saved]));upd()}});
upd();
"""


def git(*args: str) -> subprocess.CompletedProcess[bytes]:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True)


def changed_word_ids(before: str) -> list[str]:
    result = git("diff", "--name-only", "--diff-filter=AM", before, "--", AUDIO_DIR)
    if result.returncode != 0:
        raise SystemExit(result.stderr.decode("utf-8", "replace").strip())
    return [Path(line).stem for line in result.stdout.decode("utf-8").splitlines()]


def old_recording(word_id: str, before: str) -> bytes | None:
    result = git("show", f"{before}:{AUDIO_DIR}/{word_id}.mp3")
    return result.stdout if result.returncode == 0 else None


def data_uri(audio: bytes) -> str:
    return "data:audio/mpeg;base64," + base64.b64encode(audio).decode("ascii")


def render_row(word: dict, before: str) -> str:
    word_id = word["word_id"]
    current = (ROOT / AUDIO_DIR / f"{word_id}.mp3").read_bytes()
    # A new recording gets a new mark, so an old "bad" does not stick to it.
    mark = f"{word_id}:{hashlib.sha256(current).hexdigest()[:12]}"
    old = old_recording(word_id, before)
    old_button = ""
    if old is not None and old != current:
        old_button = f'<button class="old" data-src="{data_uri(old)}">Попередній</button>'
    hebrew, sound, meaning = (
        html.escape(word[key]) for key in ("hebrew", "transcription", "ukrainian")
    )
    return (
        f'<li data-id="{word_id}" data-mark="{mark}"><button class="p" aria-label="Слухати {sound}" '
        f'data-src="{data_uri(current)}">▶</button><div><b dir="rtl" lang="he">{hebrew}</b>'
        f'<span class="t">{sound}</span><span>{meaning}</span>{old_button}</div>'
        '<label><input type="checkbox"> погано</label></li>'
    )


def render_page(first: list[dict], rest: list[dict], before: str) -> str:
    sections = "".join(
        f"<h2>{title}: {len(words)}</h2><ol>"
        + "\n".join(render_row(word, before) for word in words)
        + "</ol>"
        for title, words in (("Послухати насамперед", first), ("Слова", rest))
        if words
    )
    first_button = '<button id="m">Слухати перші</button> ' if first else ""
    return (
        '<!DOCTYPE html><html lang="uk"><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width,initial-scale=1">'
        f"<title>Перевірка озвучки</title><style>{CSS}</style><h1>Перевірка озвучки</h1>"
        "<p>▶ грає нинішній запис. Позначте «погано», якщо щось не так: "
        "унизу збереться список. Позначки зберігаються в цьому браузері.</p>"
        f'{sections}<div id="bar">{first_button}<button id="a">Слухати всі</button>'
        '<textarea id="o" rows="2" readonly placeholder="Позначені слова"></textarea></div>'
        f"<script>const FIRST={len(first)};{JS}</script></html>"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Build a page for checking word audio.")
    parser.add_argument("--only-word-id", action="append", default=[], help="can be repeated")
    parser.add_argument("--first", action="append", default=[], help="word id to put on top")
    parser.add_argument("--before", default="HEAD", help="git version to compare with")
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    args = parser.parse_args()

    words = {
        word["word_id"]: word
        for word in json.loads((INPUT_DIR / "hebrew_words.json").read_text("utf-8-sig"))
    }
    wanted = args.only_word_id or changed_word_ids(args.before)
    wanted = list(dict.fromkeys([*args.first, *wanted]))
    if not wanted:
        print(f"No recordings changed since {args.before}. Use --only-word-id to pick words.")
        return 1
    missing = [i for i in wanted if i not in words or not (ROOT / AUDIO_DIR / f"{i}.mp3").exists()]
    if missing:
        print("No word or recording for: " + ", ".join(missing), file=sys.stderr)
        return 1

    first = [words[i] for i in dict.fromkeys(args.first)]
    rest = [words[i] for i in wanted if i not in args.first]
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(render_page(first, rest, args.before), encoding="utf-8")
    print(f"{len(wanted)} words: {args.output}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
