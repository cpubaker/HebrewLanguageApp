import 'dart:math';

import '../models/lesson_exercise.dart';
import 'verb_forms.dart';

const int verbFormTaskCount = 10;

/// Makes "choose the right form" tasks from verb tables. Every task takes
/// another verb, and the persons take turns.
List<LessonExercise> buildVerbFormExercises({
  required List<VerbForms> verbs,
  required VerbTense tense,
  required String languageCode,
  required Random random,
  int count = verbFormTaskCount,
}) {
  final chosenVerbs = List<VerbForms>.of(verbs)..shuffle(random);
  final subjects = List<VerbSubject>.of(verbSubjects[tense]!)..shuffle(random);

  return <LessonExercise>[
    for (var index = 0; index < min(count, chosenVerbs.length); index += 1)
      buildVerbFormExercise(
        verb: chosenVerbs[index],
        tense: tense,
        subject: subjects[index % subjects.length],
        languageCode: languageCode,
        random: random,
      ),
  ];
}

LessonExercise buildVerbFormExercise({
  required VerbForms verb,
  required VerbTense tense,
  required VerbSubject subject,
  required String languageCode,
  required Random random,
}) {
  LocalizedText only(String text) => LocalizedText({languageCode: text});
  HebrewPhrase phrase(String text, String pronunciation) =>
      HebrewPhrase(text: text, pronunciation: only(pronunciation));

  final forms = verb.byTense[tense]!;
  final answer = forms[subject.form];
  final pronoun = subject.pronoun.text;
  final pronounSay = subject.pronoun.pronunciation.forLanguage(languageCode);
  final speaker = subject.speaker?.forLanguage(languageCode);
  final question = _question[tense]!
      .forLanguage(languageCode)
      .replaceFirst('{verb}', verb.title);

  return LessonExercise(
    id: '${verb.id}_${tense.name}_${subject.form}',
    type: LessonExerciseType.choose,
    prompt: only(speaker == null ? question : '$question $speaker'),
    phrase: phrase('$pronoun ___', '$pronounSay ___'),
    options: <ExerciseOption>[
      ExerciseOption(
        phrase: phrase(answer.text, answer.pronunciation),
        isCorrect: true,
      ),
      for (final form in _wrongForms(forms, tense, subject, random))
        ExerciseOption(phrase: phrase(form.text, form.pronunciation)),
    ],
    result: phrase(
      '$pronoun ${answer.text}',
      '$pronounSay ${answer.pronunciation}',
    ),
    meaning: only(
      _infinitive
          .forLanguage(languageCode)
          .replaceFirst('{say}', verb.infinitive.pronunciation)
          .replaceFirst('{verb}', verb.title.toLowerCase()),
    ),
    why: only(_whyFor(subject, tense, forms).forLanguage(languageCode)),
  );
}

/// In verbs like קָנָה the "he" form already ends in ה, so "she" is told apart
/// by the added ת.
LocalizedText _whyFor(
  VerbSubject subject,
  VerbTense tense,
  List<VerbForm> forms,
) {
  final isShe = tense == VerbTense.past && subject.form == 5;
  return isShe && forms[4].text.endsWith('ה') ? _sheAddsTav : subject.why;
}

/// Two other forms of the same verb and tense. The form that is easiest to
/// confuse with the answer is always there.
List<VerbForm> _wrongForms(
  List<VerbForm> forms,
  VerbTense tense,
  VerbSubject subject,
  Random random,
) {
  final others =
      verbSubjects[tense]!.map((other) => other.form).toSet().difference(<int>{
        subject.form,
        subject.rival,
        ...subject.avoid,
      }).toList()..shuffle(random);

  final used = <VerbForm>[forms[subject.form]];
  for (final index in <int>[subject.rival, ...others]) {
    final form = forms[index];
    // "You" to a man and "she" share a form in the future tense.
    final isRepeat = used.any(
      (other) =>
          other.text == form.text || other.pronunciation == form.pronunciation,
    );
    if (!isRepeat) {
      used.add(form);
    }
    if (used.length == 3) {
      break;
    }
  }
  return used.sublist(1);
}

/// Who does the action, and which line of the verb table fits.
class VerbSubject {
  const VerbSubject({
    required this.form,
    required this.pronoun,
    required this.rival,
    required this.why,
    this.speaker,
    this.avoid = const <int>{},
  });

  final int form;
  final HebrewPhrase pronoun;

  /// The form people most often say instead.
  final int rival;
  final LocalizedText why;

  /// Said in the question when the pronoun does not show the gender.
  final LocalizedText? speaker;

  /// Forms that are also heard with this pronoun in everyday speech, so they
  /// must not be shown as mistakes.
  final Set<int> avoid;
}

const Map<VerbTense, LocalizedText> _question = <VerbTense, LocalizedText>{
  VerbTense.present: LocalizedText({
    'uk': '“{verb}”, теперішній час. Яка форма підходить?',
    'en': '“{verb}”, present tense. Which form fits?',
  }),
  VerbTense.past: LocalizedText({
    'uk': '“{verb}”, минулий час. Яка форма підходить?',
    'en': '“{verb}”, past tense. Which form fits?',
  }),
  VerbTense.future: LocalizedText({
    'uk': '“{verb}”, майбутній час. Яка форма підходить?',
    'en': '“{verb}”, future tense. Which form fits?',
  }),
};

const LocalizedText _infinitive = LocalizedText({
  'uk': 'Інфінітив: {say}, {verb}',
  'en': 'Infinitive: {say}, {verb}',
});

const LocalizedText _sheAddsTav = LocalizedText({
  'uk': '“Він” тут уже має ה в кінці, а у формі “вона” перед нею ще ת: “та”.',
  'en':
      '“He” already ends in ה here, and the “she” form has ת before it: “ta”.',
});

const HebrewPhrase _ani = HebrewPhrase(
  text: 'אֲנִי',
  pronunciation: LocalizedText({'uk': 'анí', 'en': 'aní'}),
);
const HebrewPhrase _ata = HebrewPhrase(
  text: 'אַתָּה',
  pronunciation: LocalizedText({'uk': 'атá', 'en': 'atá'}),
);
const HebrewPhrase _at = HebrewPhrase(
  text: 'אַתְּ',
  pronunciation: LocalizedText({'uk': 'ат', 'en': 'at'}),
);
const HebrewPhrase _hu = HebrewPhrase(
  text: 'הוּא',
  pronunciation: LocalizedText({'uk': 'гу', 'en': 'hu'}),
);
const HebrewPhrase _hi = HebrewPhrase(
  text: 'הִיא',
  pronunciation: LocalizedText({'uk': 'гі', 'en': 'hi'}),
);
const HebrewPhrase _anakhnu = HebrewPhrase(
  text: 'אֲנַחְנוּ',
  pronunciation: LocalizedText({'uk': 'анáхну', 'en': 'anákhnu'}),
);
const HebrewPhrase _atem = HebrewPhrase(
  text: 'אַתֶּם',
  pronunciation: LocalizedText({'uk': 'атéм', 'en': 'atém'}),
);
const HebrewPhrase _hem = HebrewPhrase(
  text: 'הֵם',
  pronunciation: LocalizedText({'uk': 'гем', 'en': 'hem'}),
);
const HebrewPhrase _hen = HebrewPhrase(
  text: 'הֵן',
  pronunciation: LocalizedText({'uk': 'ген', 'en': 'hen'}),
);

/// The feminine plural "you" is left out of the past and the future: in speech
/// the common form is used for everyone.
const Map<VerbTense, List<VerbSubject>>
verbSubjects = <VerbTense, List<VerbSubject>>{
  VerbTense.present: <VerbSubject>[
    VerbSubject(
      form: 0,
      pronoun: _ani,
      rival: 1,
      speaker: LocalizedText({
        'uk': 'Каже чоловік.',
        'en': 'A man is speaking.',
      }),
      why: LocalizedText({
        'uk': 'Чоловік говорить про себе чоловічою формою однини.',
        'en':
            'A man uses the masculine singular form when speaking about '
            'himself.',
      }),
    ),
    VerbSubject(
      form: 1,
      pronoun: _ani,
      rival: 0,
      speaker: LocalizedText({
        'uk': 'Каже жінка.',
        'en': 'A woman is speaking.',
      }),
      why: LocalizedText({
        'uk': 'Жінка говорить про себе жіночою формою однини.',
        'en':
            'A woman uses the feminine singular form when speaking about '
            'herself.',
      }),
    ),
    VerbSubject(
      form: 0,
      pronoun: _ata,
      rival: 1,
      why: LocalizedText({
        'uk': 'אַתָּה кажуть до чоловіка, тому форма чоловіча.',
        'en': 'אַתָּה is said to a man, so the form is masculine.',
      }),
    ),
    VerbSubject(
      form: 1,
      pronoun: _at,
      rival: 0,
      why: LocalizedText({
        'uk': 'אַתְּ кажуть до жінки, тому форма жіноча.',
        'en': 'אַתְּ is said to a woman, so the form is feminine.',
      }),
    ),
    VerbSubject(
      form: 0,
      pronoun: _hu,
      rival: 1,
      why: LocalizedText({
        'uk': 'З “він” потрібна чоловіча форма однини.',
        'en': '“He” needs the masculine singular form.',
      }),
    ),
    VerbSubject(
      form: 1,
      pronoun: _hi,
      rival: 0,
      why: LocalizedText({
        'uk': 'З “вона” потрібна жіноча форма однини.',
        'en': '“She” needs the feminine singular form.',
      }),
    ),
    VerbSubject(
      form: 2,
      pronoun: _anakhnu,
      rival: 3,
      speaker: LocalizedText({
        'uk': 'Кажуть чоловік і жінка.',
        'en': 'A man and a woman are speaking.',
      }),
      why: LocalizedText({
        'uk': 'Для змішаної групи беруть чоловічу множину, з “ім” у кінці.',
        'en': 'A mixed group takes the masculine plural, ending in “im”.',
      }),
    ),
    VerbSubject(
      form: 2,
      pronoun: _hem,
      rival: 3,
      why: LocalizedText({
        'uk': 'הֵם кажуть про чоловіків або змішану групу, тому в кінці “ім”.',
        'en': 'הֵם means men or a mixed group, so the form ends in “im”.',
      }),
    ),
    VerbSubject(
      form: 3,
      pronoun: _hen,
      rival: 2,
      why: LocalizedText({
        'uk': 'הֵן кажуть про жінок, тому в кінці “от”.',
        'en': 'הֵן means women, so the form ends in “ot”.',
      }),
    ),
  ],
  VerbTense.past: <VerbSubject>[
    VerbSubject(
      form: 0,
      pronoun: _ani,
      rival: 3,
      why: LocalizedText({
        'uk': 'У формі “я” в кінці “ті”. Так каже і чоловік, і жінка.',
        'en': 'The “I” form ends in “ti”. Men and women say it the same.',
      }),
    ),
    VerbSubject(
      form: 2,
      pronoun: _ata,
      rival: 3,
      why: LocalizedText({
        'uk': 'До чоловіка в кінці “та”, до жінки просто “т”.',
        'en': 'To a man it ends in “ta”, to a woman just in “t”.',
      }),
    ),
    VerbSubject(
      form: 3,
      pronoun: _at,
      rival: 2,
      why: LocalizedText({
        'uk': 'До жінки в кінці просто “т”, до чоловіка “та”.',
        'en': 'To a woman it ends just in “t”, to a man in “ta”.',
      }),
    ),
    VerbSubject(
      form: 4,
      pronoun: _hu,
      rival: 5,
      why: LocalizedText({
        'uk': '“Він” має найкоротшу форму, без особового закінчення.',
        'en': '“He” has the shortest form, with no personal ending.',
      }),
    ),
    VerbSubject(
      form: 5,
      pronoun: _hi,
      rival: 4,
      why: LocalizedText({
        'uk': 'У формі “вона” в кінці додається ה, звук “а”.',
        'en': 'The “she” form adds ה at the end, the sound “a”.',
      }),
    ),
    VerbSubject(
      form: 6,
      pronoun: _anakhnu,
      rival: 9,
      why: LocalizedText({
        'uk': 'У формі “ми” в кінці “ну”, як у слові אֲנַחְנוּ.',
        'en': 'The “we” form ends in “nu”, like the word אֲנַחְנוּ.',
      }),
    ),
    VerbSubject(
      form: 7,
      pronoun: _atem,
      rival: 6,
      why: LocalizedText({
        'uk': 'У формі “ви” в кінці “тем”, як у слові אַתֶּם.',
        'en':
            'The “you” form for a group ends in “tem”, like the word '
            'אַתֶּם.',
      }),
    ),
    VerbSubject(
      form: 9,
      pronoun: _hem,
      rival: 6,
      why: LocalizedText({
        'uk': 'У формі “вони” в кінці “у”.',
        'en': 'The “they” form ends in “u”.',
      }),
    ),
  ],
  VerbTense.future: <VerbSubject>[
    VerbSubject(
      form: 0,
      pronoun: _ani,
      rival: 5,
      // The "he" form is often heard with "I" in casual speech.
      avoid: <int>{3},
      why: LocalizedText({
        'uk': 'Форма “я” починається з א.',
        'en': 'The “I” form starts with א.',
      }),
    ),
    VerbSubject(
      form: 1,
      pronoun: _ata,
      rival: 2,
      why: LocalizedText({
        'uk':
            'Форма “ти” починається з ת. Звук “і” в кінці додають лише до жінки.',
        'en':
            'The “you” form starts with ת. The final “i” is added only for '
            'a woman.',
      }),
    ),
    VerbSubject(
      form: 2,
      pronoun: _at,
      rival: 1,
      why: LocalizedText({
        'uk': 'Форма “ти” починається з ת, а до жінки в кінці ще “і”.',
        'en':
            'The “you” form starts with ת, and for a woman it also ends in '
            '“i”.',
      }),
    ),
    VerbSubject(
      form: 3,
      pronoun: _hu,
      rival: 4,
      why: LocalizedText({
        'uk': 'Форма “він” починається з י.',
        'en': 'The “he” form starts with י.',
      }),
    ),
    VerbSubject(
      form: 4,
      pronoun: _hi,
      rival: 3,
      why: LocalizedText({
        'uk': 'Форма “вона” починається з ת, як “ти” до чоловіка.',
        'en': 'The “she” form starts with ת, like “you” to a man.',
      }),
    ),
    VerbSubject(
      form: 5,
      pronoun: _anakhnu,
      rival: 0,
      why: LocalizedText({
        'uk': 'Форма “ми” починається з נ.',
        'en': 'The “we” form starts with נ.',
      }),
    ),
    VerbSubject(
      form: 6,
      pronoun: _atem,
      rival: 8,
      why: LocalizedText({
        'uk': 'У формі “ви” на початку ת, а в кінці “у”.',
        'en': 'The “you” form for a group starts with ת and ends in “u”.',
      }),
    ),
    VerbSubject(
      form: 8,
      pronoun: _hem,
      rival: 6,
      why: LocalizedText({
        'uk': 'У формі “вони” на початку י, а в кінці “у”.',
        'en': 'The “they” form starts with י and ends in “u”.',
      }),
    ),
  ],
};
