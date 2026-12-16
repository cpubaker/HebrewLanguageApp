"""Append a frequency-batch of new entries to hebrew_words.json.

Each batch is a list of (word_id, hebrew, english, ukrainian, transcription)
tuples. We append (no audio_file yet), preserving the existing 4-space indent
and the trailing newline. Run vocab_diff.py afterward to confirm the new
entries closed the expected gaps.
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGET = ROOT / "flutter_app" / "assets" / "learning" / "input" / "hebrew_words.json"
PENDING_AUDIO = ROOT / "docs" / "vocabulary_expansion" / "pending_audio.md"

BATCH_NUMBER = 6
BATCH_DATE = "2026-12-16"

# Batch 6 covers city_places, communication_media, education and shopping_money.
# Candidates left out:
#   - already in the deck under another spelling: post, synagogue, newspaper,
#     lesson, word, cash
#   - expenses (plural of the existing word_expense), small bridge (too rare)
# Corrected candidates: "abilities" became the singular "ability", and "opinion"
# uses the everyday noun instead of the one that means "knowledge, mind".
ENTRIES = [
    # city_places
    ("word_freq2k_avenue", "שְׂדֵרָה", "avenue; boulevard", "проспект; бульвар", "sdera"),
    ("word_freq2k_mall", "קַנְיוֹן", "mall", "торговий центр", "kanyon"),
    ("word_freq2k_cafe", "בֵּית קָפֶה", "café", "кав'ярня", "beit kafe"),
    ("word_freq2k_cinema", "קוֹלְנוֹעַ", "cinema", "кіно", "kolnoa"),
    ("word_freq2k_stadium", "אִצְטַדְיוֹן", "stadium", "стадіон", "itztadyon"),
    ("word_freq2k_workplace", "מְקוֹם עֲבוֹדָה", "workplace", "робоче місце", "mekom avoda"),
    ("word_freq2k_bus_stop", "תַּחֲנַת אוֹטוֹבּוּס", "bus stop", "автобусна зупинка", "tachanat otobus"),
    ("word_freq2k_firefighters", "מְכַבֵּי אֵשׁ", "fire brigade; firefighters", "пожежна служба; пожежники", "mekhabei esh"),
    ("word_freq2k_mosque", "מִסְגָּד", "mosque", "мечеть", "misgad"),
    # communication_media
    ("word_freq2k_email", "דֹּאַר אֶלֶקְטְרוֹנִי", "email", "електронна пошта", "do'ar elektroni"),
    ("word_freq2k_website", "אֲתָר", "website; site", "сайт; місце", "atar"),
    ("word_freq2k_advertisement", "פִּרְסוּם", "advertising; publication", "реклама; публікація", "pirsum"),
    ("word_freq2k_broadcast", "שִׁדּוּר", "broadcast", "трансляція", "shidur"),
    ("word_freq2k_series", "סִדְרָה", "series", "серіал; серія", "sidra"),
    ("word_freq2k_recording", "הַקְלָטָה", "recording", "запис (аудіо, відео)", "haklata"),
    ("word_freq2k_testimony", "עֵדוּת", "testimony", "свідчення", "edut"),
    ("word_freq2k_opinion", "דֵּעָה", "opinion", "думка (погляд)", "de'a"),
    ("word_freq2k_public_opinion", "דַּעַת קָהָל", "public opinion", "громадська думка", "da'at kahal"),
    ("word_freq2k_thought", "מַחְשָׁבָה", "thought", "думка (роздум)", "machshava"),
    # education
    ("word_freq2k_study", "לִמּוּד", "study; learning", "навчання; вивчення", "limud"),
    ("word_freq2k_exam", "בְּחִינָה", "examination", "іспит (синонім до מִבְחָן)", "bechina"),
    ("word_freq2k_student_f", "תַּלְמִידָה", "pupil (f)", "учениця", "talmida"),
    ("word_freq2k_uni_student", "סְטוּדֶנְט", "university student", "студент", "student"),
    ("word_freq2k_ability", "יְכֹלֶת", "ability", "здатність", "yekholet"),
    ("word_freq2k_knowledge_item", "יְדִיעָה", "news item; knowledge", "звістка; знання", "yedi'a"),
    ("word_freq2k_wisdom", "חָכְמָה", "wisdom", "мудрість", "chokhma"),
    ("word_freq2k_grammar", "דִּקְדּוּק", "grammar", "граматика", "dikduk"),
    ("word_freq2k_eraser", "מַחַק", "eraser", "гумка", "machak"),
    ("word_freq2k_private_lesson", "שִׁעוּר פְּרָטִי", "private lesson", "приватний урок", "shi'ur prati"),
    ("word_freq2k_lecturer", "מַרְצֶה", "lecturer", "лектор; викладач", "martze"),
    # shopping_money
    ("word_freq2k_costs", "עוֹלֶה", "costs; goes up", "коштує; підіймається", "ole"),
    ("word_freq2k_discount", "הֲנָחָה", "discount", "знижка", "hanacha"),
    ("word_freq2k_sale", "מִבְצָע", "special offer; operation", "акція; операція", "mivtza"),
    ("word_freq2k_banknote", "שְׁטָר", "banknote", "купюра", "shtar"),
    ("word_freq2k_change_money", "עֹדֶף", "change (money)", "решта", "odef"),
    ("word_freq2k_credit", "אַשְׁרַאי", "credit", "кредит", "ashrai"),
    ("word_freq2k_business", "עֵסֶק", "business", "бізнес; справа", "esek"),
    ("word_freq2k_transition", "מַעֲבָר", "transition; crossing", "перехід", "ma'avar"),
    ("word_freq2k_small_change", "כֶּסֶף קָטָן", "small change", "дрібні гроші", "kesef katan"),
    ("word_freq2k_promissory_note", "שְׁטַר חוֹב", "promissory note", "боргова розписка; вексель", "shtar chov"),
    ("word_freq2k_deal", "עִסְקָה", "deal; transaction", "ділова угода", "iska"),
    ("word_freq2k_savings", "חִסָּכוֹן", "savings", "заощадження", "chisakhon"),
]


def main() -> int:
    data = json.loads(TARGET.read_text(encoding="utf-8"))

    # Guard against duplicate word_ids.
    existing_ids = {e["word_id"] for e in data}
    new_entries = []
    skipped = []
    for word_id, hebrew, english, ukrainian, transcription in ENTRIES:
        if word_id in existing_ids:
            skipped.append(word_id)
            continue
        new_entries.append({
            "word_id": word_id,
            "hebrew": hebrew,
            "english": english,
            "ukrainian": ukrainian,
            "transcription": transcription,
        })

    data.extend(new_entries)
    TARGET.write_text(
        json.dumps(data, ensure_ascii=False, indent=4) + "\n",
        encoding="utf-8",
    )

    # Append queue rows to pending_audio.md (preserve everything before the
    # Queue section). We assume the file already contains the Queue and Done
    # headers from the initial scaffold.
    md = PENDING_AUDIO.read_text(encoding="utf-8")
    queue_marker = "| Batch | Date added | word_id | Hebrew | Transcription |\n|---|---|---|---|---|\n"
    if queue_marker in md:
        rows = "".join(
            f"| {BATCH_NUMBER} | {BATCH_DATE} | {e['word_id']} | {e['hebrew']} | {e['transcription']} |\n"
            for e in new_entries
        )
        md = md.replace(queue_marker, queue_marker + rows, 1)
        PENDING_AUDIO.write_text(md, encoding="utf-8")

    print(f"Appended {len(new_entries)} entries; skipped duplicates: {len(skipped)}")
    if skipped:
        for s in skipped:
            print(f"  duplicate: {s}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
