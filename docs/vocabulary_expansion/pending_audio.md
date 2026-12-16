# Pending audio for new vocabulary

Words added to `hebrew_words.json` without an `audio_file` value live here until audio is generated.

## How to use

When adding a frequency-batch entry to `hebrew_words.json`:

1. Add the entry without an `audio_file` field (the field is optional per `flutter_app/assets/learning/input/AGENTS.md`).
2. Append the `word_id` to the **Queue** table below with batch number and date.
3. After running `scripts/generate_word_audio_elevenlabs.py` for the queued ids, move the rows to the **Done** section and add the `audio_file` field to the JSON entries.

## Queue

| Batch | Date added | word_id | Hebrew | Transcription |
|---|---|---|---|---|
| 6 | 2026-12-16 | word_freq2k_avenue | שְׂדֵרָה | sdera |
| 6 | 2026-12-16 | word_freq2k_mall | קַנְיוֹן | kanyon |
| 6 | 2026-12-16 | word_freq2k_cafe | בֵּית קָפֶה | beit kafe |
| 6 | 2026-12-16 | word_freq2k_cinema | קוֹלְנוֹעַ | kolnoa |
| 6 | 2026-12-16 | word_freq2k_stadium | אִצְטַדְיוֹן | itztadyon |
| 6 | 2026-12-16 | word_freq2k_workplace | מְקוֹם עֲבוֹדָה | mekom avoda |
| 6 | 2026-12-16 | word_freq2k_bus_stop | תַּחֲנַת אוֹטוֹבּוּס | tachanat otobus |
| 6 | 2026-12-16 | word_freq2k_firefighters | מְכַבֵּי אֵשׁ | mekhabei esh |
| 6 | 2026-12-16 | word_freq2k_mosque | מִסְגָּד | misgad |
| 6 | 2026-12-16 | word_freq2k_email | דֹּאַר אֶלֶקְטְרוֹנִי | do'ar elektroni |
| 6 | 2026-12-16 | word_freq2k_website | אֲתָר | atar |
| 6 | 2026-12-16 | word_freq2k_advertisement | פִּרְסוּם | pirsum |
| 6 | 2026-12-16 | word_freq2k_broadcast | שִׁדּוּר | shidur |
| 6 | 2026-12-16 | word_freq2k_series | סִדְרָה | sidra |
| 6 | 2026-12-16 | word_freq2k_recording | הַקְלָטָה | haklata |
| 6 | 2026-12-16 | word_freq2k_testimony | עֵדוּת | edut |
| 6 | 2026-12-16 | word_freq2k_opinion | דֵּעָה | de'a |
| 6 | 2026-12-16 | word_freq2k_public_opinion | דַּעַת קָהָל | da'at kahal |
| 6 | 2026-12-16 | word_freq2k_thought | מַחְשָׁבָה | machshava |
| 6 | 2026-12-16 | word_freq2k_study | לִמּוּד | limud |
| 6 | 2026-12-16 | word_freq2k_exam | בְּחִינָה | bechina |
| 6 | 2026-12-16 | word_freq2k_student_f | תַּלְמִידָה | talmida |
| 6 | 2026-12-16 | word_freq2k_uni_student | סְטוּדֶנְט | student |
| 6 | 2026-12-16 | word_freq2k_ability | יְכֹלֶת | yekholet |
| 6 | 2026-12-16 | word_freq2k_knowledge_item | יְדִיעָה | yedi'a |
| 6 | 2026-12-16 | word_freq2k_wisdom | חָכְמָה | chokhma |
| 6 | 2026-12-16 | word_freq2k_grammar | דִּקְדּוּק | dikduk |
| 6 | 2026-12-16 | word_freq2k_eraser | מַחַק | machak |
| 6 | 2026-12-16 | word_freq2k_private_lesson | שִׁעוּר פְּרָטִי | shi'ur prati |
| 6 | 2026-12-16 | word_freq2k_lecturer | מַרְצֶה | martze |
| 6 | 2026-12-16 | word_freq2k_costs | עוֹלֶה | ole |
| 6 | 2026-12-16 | word_freq2k_discount | הֲנָחָה | hanacha |
| 6 | 2026-12-16 | word_freq2k_sale | מִבְצָע | mivtza |
| 6 | 2026-12-16 | word_freq2k_banknote | שְׁטָר | shtar |
| 6 | 2026-12-16 | word_freq2k_change_money | עֹדֶף | odef |
| 6 | 2026-12-16 | word_freq2k_credit | אַשְׁרַאי | ashrai |
| 6 | 2026-12-16 | word_freq2k_business | עֵסֶק | esek |
| 6 | 2026-12-16 | word_freq2k_transition | מַעֲבָר | ma'avar |
| 6 | 2026-12-16 | word_freq2k_small_change | כֶּסֶף קָטָן | kesef katan |
| 6 | 2026-12-16 | word_freq2k_promissory_note | שְׁטַר חוֹב | shtar chov |
| 6 | 2026-12-16 | word_freq2k_deal | עִסְקָה | iska |
| 6 | 2026-12-16 | word_freq2k_savings | חִסָּכוֹן | chisakhon |

## Done

| Batch | Date generated | word_id | audio_file |
|---|---|---|---|
| 5 | 2026-06-04 | word_freq2k_sour_cream | words/word_freq2k_sour_cream.mp3 |
| 5 | 2026-06-04 | word_freq2k_rice | words/word_freq2k_rice.mp3 |
| 5 | 2026-06-04 | word_freq2k_chicken | words/word_freq2k_chicken.mp3 |
| 5 | 2026-06-04 | word_freq2k_lamb | words/word_freq2k_lamb.mp3 |
| 5 | 2026-06-04 | word_freq2k_sausage | words/word_freq2k_sausage.mp3 |
| 5 | 2026-06-04 | word_freq2k_salted_fish | words/word_freq2k_salted_fish.mp3 |
| 5 | 2026-06-04 | word_freq2k_fruits | words/word_freq2k_fruits.mp3 |
| 5 | 2026-06-04 | word_freq2k_vegetables | words/word_freq2k_vegetables.mp3 |
| 5 | 2026-06-04 | word_freq2k_grapes | words/word_freq2k_grapes.mp3 |
| 5 | 2026-06-04 | word_freq2k_cherry | words/word_freq2k_cherry.mp3 |
| 5 | 2026-06-04 | word_freq2k_strawberry | words/word_freq2k_strawberry.mp3 |
| 5 | 2026-06-04 | word_freq2k_lettuce | words/word_freq2k_lettuce.mp3 |
| 5 | 2026-06-04 | word_freq2k_green_pepper | words/word_freq2k_green_pepper.mp3 |
| 5 | 2026-06-04 | word_freq2k_meal | words/word_freq2k_meal.mp3 |
| 5 | 2026-06-04 | word_freq2k_napkin | words/word_freq2k_napkin.mp3 |
| 5 | 2026-06-04 | word_freq2k_ox | words/word_freq2k_ox.mp3 |
| 5 | 2026-06-04 | word_freq2k_sheep | words/word_freq2k_sheep.mp3 |
| 5 | 2026-06-04 | word_freq2k_donkey | words/word_freq2k_donkey.mp3 |
| 5 | 2026-06-04 | word_freq2k_rabbit | words/word_freq2k_rabbit.mp3 |
| 5 | 2026-06-04 | word_freq2k_rat | words/word_freq2k_rat.mp3 |
| 5 | 2026-06-04 | word_freq2k_eagle | words/word_freq2k_eagle.mp3 |
| 5 | 2026-06-04 | word_freq2k_fowl | words/word_freq2k_fowl.mp3 |
| 5 | 2026-06-04 | word_freq2k_rooster | words/word_freq2k_rooster.mp3 |
| 5 | 2026-06-04 | word_freq2k_hen | words/word_freq2k_hen.mp3 |
| 5 | 2026-06-04 | word_freq2k_fish_pl | words/word_freq2k_fish_pl.mp3 |
| 5 | 2026-06-04 | word_freq2k_snake | words/word_freq2k_snake.mp3 |
| 5 | 2026-06-04 | word_freq2k_mosquito | words/word_freq2k_mosquito.mp3 |
| 5 | 2026-06-04 | word_freq2k_fly | words/word_freq2k_fly.mp3 |
| 5 | 2026-06-04 | word_freq2k_spider | words/word_freq2k_spider.mp3 |
| 5 | 2026-06-04 | word_freq2k_turtle | words/word_freq2k_turtle.mp3 |
| 5 | 2026-06-04 | word_freq2k_leopard | words/word_freq2k_leopard.mp3 |
| 5 | 2026-06-04 | word_freq2k_clouds | words/word_freq2k_clouds.mp3 |
| 5 | 2026-06-04 | word_freq2k_hail | words/word_freq2k_hail.mp3 |
| 5 | 2026-06-04 | word_freq2k_degree | words/word_freq2k_degree.mp3 |
| 5 | 2026-06-04 | word_freq2k_electricity | words/word_freq2k_electricity.mp3 |
| 5 | 2026-06-04 | word_freq2k_root | words/word_freq2k_root.mp3 |
| 5 | 2026-06-04 | word_freq2k_green | words/word_freq2k_green.mp3 |
| 5 | 2026-06-04 | word_freq2k_landscape | words/word_freq2k_landscape.mp3 |
| 5 | 2026-06-04 | word_freq2k_inanimate | words/word_freq2k_inanimate.mp3 |
| 5 | 2026-06-04 | word_freq2k_darkness | words/word_freq2k_darkness.mp3 |
| 5 | 2026-06-04 | word_freq2k_spring_water | words/word_freq2k_spring_water.mp3 |
| 5 | 2026-06-04 | word_freq2k_flow | words/word_freq2k_flow.mp3 |
| 5 | 2026-06-04 | word_freq2k_imagination | words/word_freq2k_imagination.mp3 |
| 5 | 2026-06-04 | word_freq2k_column | words/word_freq2k_column.mp3 |
| 5 | 2026-06-04 | word_freq2k_dispute | words/word_freq2k_dispute.mp3 |
| 5 | 2026-06-04 | word_freq2k_importance | words/word_freq2k_importance.mp3 |
| 5 | 2026-06-04 | word_freq2k_continuation | words/word_freq2k_continuation.mp3 |
| 5 | 2026-06-04 | word_freq2k_progress | words/word_freq2k_progress.mp3 |
| 5 | 2026-06-04 | word_freq2k_supermarket | words/word_freq2k_supermarket.mp3 |
| 4 | 2026-06-04 | word_freq2k_grandson | words/word_freq2k_grandson.mp3 |
| 4 | 2026-06-04 | word_freq2k_granddaughter | words/word_freq2k_granddaughter.mp3 |
| 4 | 2026-06-04 | word_freq2k_nephew | words/word_freq2k_nephew.mp3 |
| 4 | 2026-06-04 | word_freq2k_niece | words/word_freq2k_niece.mp3 |
| 4 | 2026-06-04 | word_freq2k_cousin_m | words/word_freq2k_cousin_m.mp3 |
| 4 | 2026-06-04 | word_freq2k_cousin_f | words/word_freq2k_cousin_f.mp3 |
| 4 | 2026-06-04 | word_freq2k_groom | words/word_freq2k_groom.mp3 |
| 4 | 2026-06-04 | word_freq2k_bride | words/word_freq2k_bride.mp3 |
| 4 | 2026-06-04 | word_freq2k_mother_in_law | words/word_freq2k_mother_in_law.mp3 |
| 4 | 2026-06-04 | word_freq2k_parents | words/word_freq2k_parents.mp3 |
| 4 | 2026-06-04 | word_freq2k_baby_girl | words/word_freq2k_baby_girl.mp3 |
| 4 | 2026-06-04 | word_freq2k_naara | words/word_freq2k_naara.mp3 |
| 4 | 2026-06-04 | word_freq2k_neighbor_f | words/word_freq2k_neighbor_f.mp3 |
| 4 | 2026-06-04 | word_freq2k_relative | words/word_freq2k_relative.mp3 |
| 4 | 2026-06-04 | word_freq2k_widow | words/word_freq2k_widow.mp3 |
| 4 | 2026-06-04 | word_freq2k_divorced | words/word_freq2k_divorced.mp3 |
| 4 | 2026-06-04 | word_freq2k_nail | words/word_freq2k_nail.mp3 |
| 4 | 2026-06-04 | word_freq2k_hips | words/word_freq2k_hips.mp3 |
| 4 | 2026-06-04 | word_freq2k_ankle | words/word_freq2k_ankle.mp3 |
| 4 | 2026-06-04 | word_freq2k_lung | words/word_freq2k_lung.mp3 |
| 4 | 2026-06-04 | word_freq2k_kidney | words/word_freq2k_kidney.mp3 |
| 4 | 2026-06-04 | word_freq2k_stomach | words/word_freq2k_stomach.mp3 |
| 4 | 2026-06-04 | word_freq2k_muscle | words/word_freq2k_muscle.mp3 |
| 4 | 2026-06-04 | word_freq2k_brain | words/word_freq2k_brain.mp3 |
| 4 | 2026-06-04 | word_freq2k_flu | words/word_freq2k_flu.mp3 |
| 4 | 2026-06-04 | word_freq2k_cold_illness | words/word_freq2k_cold_illness.mp3 |
| 4 | 2026-06-04 | word_freq2k_headache | words/word_freq2k_headache.mp3 |
| 4 | 2026-06-04 | word_freq2k_cough | words/word_freq2k_cough.mp3 |
| 4 | 2026-06-04 | word_freq2k_nausea | words/word_freq2k_nausea.mp3 |
| 4 | 2026-06-04 | word_freq2k_fracture | words/word_freq2k_fracture.mp3 |
| 4 | 2026-06-04 | word_freq2k_pharmacy | words/word_freq2k_pharmacy.mp3 |
| 4 | 2026-06-04 | word_freq2k_syringe | words/word_freq2k_syringe.mp3 |
| 4 | 2026-06-04 | word_freq2k_vaccination | words/word_freq2k_vaccination.mp3 |
| 4 | 2026-06-04 | word_freq2k_diet | words/word_freq2k_diet.mp3 |
| 4 | 2026-06-04 | word_freq2k_shirt | words/word_freq2k_shirt.mp3 |
| 4 | 2026-06-04 | word_freq2k_jeans | words/word_freq2k_jeans.mp3 |
| 4 | 2026-06-04 | word_freq2k_tshirt | words/word_freq2k_tshirt.mp3 |
| 4 | 2026-06-04 | word_freq2k_jacket | words/word_freq2k_jacket.mp3 |
| 4 | 2026-06-04 | word_freq2k_boots | words/word_freq2k_boots.mp3 |
| 4 | 2026-06-04 | word_freq2k_sandals | words/word_freq2k_sandals.mp3 |
| 4 | 2026-06-04 | word_freq2k_sneakers | words/word_freq2k_sneakers.mp3 |
| 4 | 2026-06-04 | word_freq2k_tights | words/word_freq2k_tights.mp3 |
| 4 | 2026-06-04 | word_freq2k_tie | words/word_freq2k_tie.mp3 |
| 4 | 2026-06-04 | word_freq2k_sunglasses | words/word_freq2k_sunglasses.mp3 |
| 4 | 2026-06-04 | word_freq2k_earring | words/word_freq2k_earring.mp3 |
| 4 | 2026-06-04 | word_freq2k_wristwatch | words/word_freq2k_wristwatch.mp3 |
| 4 | 2026-06-04 | word_freq2k_swimsuit | words/word_freq2k_swimsuit.mp3 |
| 4 | 2026-06-04 | word_freq2k_pajamas | words/word_freq2k_pajamas.mp3 |
| 4 | 2026-06-04 | word_freq2k_bra | words/word_freq2k_bra.mp3 |
| 4 | 2026-06-04 | word_freq2k_wardrobe | words/word_freq2k_wardrobe.mp3 |
| 3 | 2026-06-04 | word_freq2k_cool_adj | words/word_freq2k_cool_adj.mp3 |
| 3 | 2026-06-04 | word_freq2k_wet | words/word_freq2k_wet.mp3 |
| 3 | 2026-06-04 | word_freq2k_dirty | words/word_freq2k_dirty.mp3 |
| 3 | 2026-06-04 | word_freq2k_confused | words/word_freq2k_confused.mp3 |
| 3 | 2026-06-04 | word_freq2k_boring | words/word_freq2k_boring.mp3 |
| 3 | 2026-06-04 | word_freq2k_complicated | words/word_freq2k_complicated.mp3 |
| 3 | 2026-06-04 | word_freq2k_famous | words/word_freq2k_famous.mp3 |
| 3 | 2026-06-04 | word_freq2k_real | words/word_freq2k_real.mp3 |
| 3 | 2026-06-04 | word_freq2k_suitable | words/word_freq2k_suitable.mp3 |
| 3 | 2026-06-04 | word_freq2k_similar | words/word_freq2k_similar.mp3 |
| 3 | 2026-06-04 | word_freq2k_shared | words/word_freq2k_shared.mp3 |
| 3 | 2026-06-04 | word_freq2k_whole_adj | words/word_freq2k_whole_adj.mp3 |
| 3 | 2026-06-04 | word_freq2k_broken | words/word_freq2k_broken.mp3 |
| 3 | 2026-06-04 | word_freq2k_free_adj | words/word_freq2k_free_adj.mp3 |
| 3 | 2026-06-04 | word_freq2k_occupied | words/word_freq2k_occupied.mp3 |
| 3 | 2026-06-04 | word_freq2k_delicious | words/word_freq2k_delicious.mp3 |
| 3 | 2026-06-04 | word_freq2k_ripe | words/word_freq2k_ripe.mp3 |
| 3 | 2026-06-04 | word_freq2k_polite | words/word_freq2k_polite.mp3 |
| 3 | 2026-06-04 | word_freq2k_rude | words/word_freq2k_rude.mp3 |
| 3 | 2026-06-04 | word_freq2k_stingy | words/word_freq2k_stingy.mp3 |
| 3 | 2026-06-04 | word_freq2k_coward | words/word_freq2k_coward.mp3 |
| 3 | 2026-06-04 | word_freq2k_dangerous | words/word_freq2k_dangerous.mp3 |
| 3 | 2026-06-04 | word_freq2k_funny | words/word_freq2k_funny.mp3 |
| 3 | 2026-06-04 | word_freq2k_rude_spirit | words/word_freq2k_rude_spirit.mp3 |
| 3 | 2026-06-04 | word_freq2k_stubborn | words/word_freq2k_stubborn.mp3 |
| 3 | 2026-06-04 | word_freq2k_lazy | words/word_freq2k_lazy.mp3 |
| 3 | 2026-06-04 | word_freq2k_diligent | words/word_freq2k_diligent.mp3 |
| 3 | 2026-06-04 | word_freq2k_main_adj | words/word_freq2k_main_adj.mp3 |
| 3 | 2026-06-04 | word_freq2k_special | words/word_freq2k_special.mp3 |
| 3 | 2026-06-04 | word_freq2k_wonderful | words/word_freq2k_wonderful.mp3 |
| 3 | 2026-06-04 | word_freq2k_hatred | words/word_freq2k_hatred.mp3 |
| 3 | 2026-06-04 | word_freq2k_joy | words/word_freq2k_joy.mp3 |
| 3 | 2026-06-04 | word_freq2k_sadness | words/word_freq2k_sadness.mp3 |
| 3 | 2026-06-04 | word_freq2k_anger | words/word_freq2k_anger.mp3 |
| 3 | 2026-06-04 | word_freq2k_anxiety | words/word_freq2k_anxiety.mp3 |
| 3 | 2026-06-04 | word_freq2k_worry | words/word_freq2k_worry.mp3 |
| 3 | 2026-06-04 | word_freq2k_faith | words/word_freq2k_faith.mp3 |
| 3 | 2026-06-04 | word_freq2k_confidence | words/word_freq2k_confidence.mp3 |
| 3 | 2026-06-04 | word_freq2k_pride | words/word_freq2k_pride.mp3 |
| 3 | 2026-06-04 | word_freq2k_shame | words/word_freq2k_shame.mp3 |
| 3 | 2026-06-04 | word_freq2k_disgrace | words/word_freq2k_disgrace.mp3 |
| 3 | 2026-06-04 | word_freq2k_enthusiasm | words/word_freq2k_enthusiasm.mp3 |
| 3 | 2026-06-04 | word_freq2k_feeling | words/word_freq2k_feeling.mp3 |
| 3 | 2026-06-04 | word_freq2k_fatigue | words/word_freq2k_fatigue.mp3 |
| 3 | 2026-06-04 | word_freq2k_rest | words/word_freq2k_rest.mp3 |
| 3 | 2026-06-04 | word_freq2k_desire | words/word_freq2k_desire.mp3 |
| 3 | 2026-06-04 | word_freq2k_sorrow | words/word_freq2k_sorrow.mp3 |
| 3 | 2026-06-04 | word_freq2k_compassion | words/word_freq2k_compassion.mp3 |
| 3 | 2026-06-04 | word_freq2k_patience | words/word_freq2k_patience.mp3 |
| 3 | 2026-06-04 | word_freq2k_tranquility | words/word_freq2k_tranquility.mp3 |
| 2 | 2026-06-04 | word_freq2k_eizo | words/word_freq2k_eizo.mp3 |
| 2 | 2026-06-04 | word_freq2k_haim | words/word_freq2k_haim.mp3 |
| 2 | 2026-06-04 | word_freq2k_meat_meat | words/word_freq2k_meat_meat.mp3 |
| 2 | 2026-06-04 | word_freq2k_maspik | words/word_freq2k_maspik.mp3 |
| 2 | 2026-06-04 | word_freq2k_yoter | words/word_freq2k_yoter.mp3 |
| 2 | 2026-06-04 | word_freq2k_pachot | words/word_freq2k_pachot.mp3 |
| 2 | 2026-06-04 | word_freq2k_haki | words/word_freq2k_haki.mp3 |
| 2 | 2026-06-04 | word_freq2k_beyoter | words/word_freq2k_beyoter.mp3 |
| 2 | 2026-06-04 | word_freq2k_kol_every | words/word_freq2k_kol_every.mp3 |
| 2 | 2026-06-04 | word_freq2k_eizeshehu | words/word_freq2k_eizeshehu.mp3 |
| 2 | 2026-06-04 | word_freq2k_eizoshehi | words/word_freq2k_eizoshehi.mp3 |
| 2 | 2026-06-04 | word_freq2k_gray | words/word_freq2k_gray.mp3 |
| 2 | 2026-06-04 | word_freq2k_purple | words/word_freq2k_purple.mp3 |
| 2 | 2026-06-04 | word_freq2k_beige | words/word_freq2k_beige.mp3 |
| 2 | 2026-06-04 | word_freq2k_turquoise | words/word_freq2k_turquoise.mp3 |
| 2 | 2026-06-04 | word_freq2k_burgundy | words/word_freq2k_burgundy.mp3 |
| 2 | 2026-06-04 | word_freq2k_shilshom | words/word_freq2k_shilshom.mp3 |
| 2 | 2026-06-04 | word_freq2k_mochrotayim | words/word_freq2k_mochrotayim.mp3 |
| 2 | 2026-06-04 | word_freq2k_tzohorayim | words/word_freq2k_tzohorayim.mp3 |
| 2 | 2026-06-04 | word_freq2k_afternoon | words/word_freq2k_afternoon.mp3 |
| 2 | 2026-06-04 | word_freq2k_chatzot | words/word_freq2k_chatzot.mp3 |
| 2 | 2026-06-04 | word_freq2k_paam | words/word_freq2k_paam.mp3 |
| 2 | 2026-06-04 | word_freq2k_achar_kakh | words/word_freq2k_achar_kakh.mp3 |
| 2 | 2026-06-04 | word_freq2k_lifnei_khen | words/word_freq2k_lifnei_khen.mp3 |
| 2 | 2026-06-04 | word_freq2k_miyad | words/word_freq2k_miyad.mp3 |
| 2 | 2026-06-04 | word_freq2k_bekarov | words/word_freq2k_bekarov.mp3 |
| 2 | 2026-06-04 | word_freq2k_leat | words/word_freq2k_leat.mp3 |
| 2 | 2026-06-04 | word_freq2k_maher | words/word_freq2k_maher.mp3 |
| 2 | 2026-06-04 | word_freq2k_shabbat | words/word_freq2k_shabbat.mp3 |
| 2 | 2026-06-04 | word_freq2k_stav | words/word_freq2k_stav.mp3 |
| 2 | 2026-06-04 | word_freq2k_life | words/word_freq2k_life.mp3 |
| 2 | 2026-06-04 | word_freq2k_freedom | words/word_freq2k_freedom.mp3 |
| 2 | 2026-06-04 | word_freq2k_beauty | words/word_freq2k_beauty.mp3 |
| 2 | 2026-06-04 | word_freq2k_power | words/word_freq2k_power.mp3 |
| 2 | 2026-06-04 | word_freq2k_weakness | words/word_freq2k_weakness.mp3 |
| 2 | 2026-06-04 | word_freq2k_reason | words/word_freq2k_reason.mp3 |
| 2 | 2026-06-04 | word_freq2k_difference | words/word_freq2k_difference.mp3 |
| 2 | 2026-06-04 | word_freq2k_fact | words/word_freq2k_fact.mp3 |
| 2 | 2026-06-04 | word_freq2k_information | words/word_freq2k_information.mp3 |
| 2 | 2026-06-04 | word_freq2k_point | words/word_freq2k_point.mp3 |
| 2 | 2026-06-04 | word_freq2k_size | words/word_freq2k_size.mp3 |
| 2 | 2026-06-04 | word_freq2k_height | words/word_freq2k_height.mp3 |
| 2 | 2026-06-04 | word_freq2k_length | words/word_freq2k_length.mp3 |
| 2 | 2026-06-04 | word_freq2k_distance | words/word_freq2k_distance.mp3 |
| 2 | 2026-06-04 | word_freq2k_type | words/word_freq2k_type.mp3 |
| 2 | 2026-06-04 | word_freq2k_thing | words/word_freq2k_thing.mp3 |
| 2 | 2026-06-04 | word_freq2k_matter | words/word_freq2k_matter.mp3 |
| 2 | 2026-06-04 | word_freq2k_subject | words/word_freq2k_subject.mp3 |
| 2 | 2026-06-04 | word_freq2k_state | words/word_freq2k_state.mp3 |
| 2 | 2026-06-04 | word_freq2k_change | words/word_freq2k_change.mp3 |
| 1 | 2026-06-04 | word_freq2k_but | words/word_freq2k_but.mp3 |
| 1 | 2026-06-04 | word_freq2k_or | words/word_freq2k_or.mp3 |
| 1 | 2026-06-04 | word_freq2k_ki | words/word_freq2k_ki.mp3 |
| 1 | 2026-06-04 | word_freq2k_she | words/word_freq2k_she.mp3 |
| 1 | 2026-06-04 | word_freq2k_gam | words/word_freq2k_gam.mp3 |
| 1 | 2026-06-04 | word_freq2k_only | words/word_freq2k_only.mp3 |
| 1 | 2026-06-04 | word_freq2k_od | words/word_freq2k_od.mp3 |
| 1 | 2026-06-04 | word_freq2k_already | words/word_freq2k_already.mp3 |
| 1 | 2026-06-04 | word_freq2k_however | words/word_freq2k_however.mp3 |
| 1 | 2026-06-04 | word_freq2k_bekhol_zot | words/word_freq2k_bekhol_zot.mp3 |
| 1 | 2026-06-04 | word_freq2k_therefore | words/word_freq2k_therefore.mp3 |
| 1 | 2026-06-04 | word_freq2k_mipnei_she | words/word_freq2k_mipnei_she.mp3 |
| 1 | 2026-06-04 | word_freq2k_keivan_she | words/word_freq2k_keivan_she.mp3 |
| 1 | 2026-06-04 | word_freq2k_bizman_she | words/word_freq2k_bizman_she.mp3 |
| 1 | 2026-06-04 | word_freq2k_kshe | words/word_freq2k_kshe.mp3 |
| 1 | 2026-06-04 | word_freq2k_lifnei_she | words/word_freq2k_lifnei_she.mp3 |
| 1 | 2026-06-04 | word_freq2k_acharei_she | words/word_freq2k_acharei_she.mp3 |
| 1 | 2026-06-04 | word_freq2k_beod_she | words/word_freq2k_beod_she.mp3 |
| 1 | 2026-06-04 | word_freq2k_kedei | words/word_freq2k_kedei.mp3 |
| 1 | 2026-06-04 | word_freq2k_kedei_she | words/word_freq2k_kedei_she.mp3 |
| 1 | 2026-06-04 | word_freq2k_beetzem | words/word_freq2k_beetzem.mp3 |
| 1 | 2026-06-04 | word_freq2k_beemet | words/word_freq2k_beemet.mp3 |
| 1 | 2026-06-04 | word_freq2k_bediyuk | words/word_freq2k_bediyuk.mp3 |
| 1 | 2026-06-04 | word_freq2k_beikar | words/word_freq2k_beikar.mp3 |
| 1 | 2026-06-04 | word_freq2k_bimyukhad | words/word_freq2k_bimyukhad.mp3 |
| 1 | 2026-06-04 | word_freq2k_bekhol_ofen | words/word_freq2k_bekhol_ofen.mp3 |
| 1 | 2026-06-04 | word_freq2k_bekhol_mikre | words/word_freq2k_bekhol_mikre.mp3 |
| 1 | 2026-06-04 | word_freq2k_af_al_pi_khen | words/word_freq2k_af_al_pi_khen.mp3 |
| 1 | 2026-06-04 | word_freq2k_klomar | words/word_freq2k_klomar.mp3 |
| 1 | 2026-06-04 | word_freq2k_lemashal | words/word_freq2k_lemashal.mp3 |
| 1 | 2026-06-04 | word_freq2k_kemo_khen | words/word_freq2k_kemo_khen.mp3 |
| 1 | 2026-06-04 | word_freq2k_chutz_mi | words/word_freq2k_chutz_mi.mp3 |
| 1 | 2026-06-04 | word_freq2k_milvad | words/word_freq2k_milvad.mp3 |
| 1 | 2026-06-04 | word_freq2k_leumat | words/word_freq2k_leumat.mp3 |
| 1 | 2026-06-04 | word_freq2k_mitokh | words/word_freq2k_mitokh.mp3 |
| 1 | 2026-06-04 | word_freq2k_harei | words/word_freq2k_harei.mp3 |
| 1 | 2026-06-04 | word_freq2k_davka | words/word_freq2k_davka.mp3 |
| 1 | 2026-06-04 | word_freq2k_afilu | words/word_freq2k_afilu.mp3 |
| 1 | 2026-06-04 | word_freq2k_we | words/word_freq2k_we.mp3 |
| 1 | 2026-06-04 | word_freq2k_this_m | words/word_freq2k_this_m.mp3 |
| 1 | 2026-06-04 | word_freq2k_this_f | words/word_freq2k_this_f.mp3 |
| 1 | 2026-06-04 | word_freq2k_that_m | words/word_freq2k_that_m.mp3 |
| 1 | 2026-06-04 | word_freq2k_that_f | words/word_freq2k_that_f.mp3 |
| 1 | 2026-06-04 | word_freq2k_here | words/word_freq2k_here.mp3 |
| 1 | 2026-06-04 | word_freq2k_meayin | words/word_freq2k_meayin.mp3 |
| 1 | 2026-06-04 | word_freq2k_kakha | words/word_freq2k_kakha.mp3 |
| 1 | 2026-06-04 | word_freq2k_kakh | words/word_freq2k_kakh.mp3 |
| 1 | 2026-06-04 | word_freq2k_other_f | words/word_freq2k_other_f.mp3 |
| 1 | 2026-06-04 | word_freq2k_atzmi | words/word_freq2k_atzmi.mp3 |
| 1 | 2026-06-04 | word_freq2k_mashehu | words/word_freq2k_mashehu.mp3 |
