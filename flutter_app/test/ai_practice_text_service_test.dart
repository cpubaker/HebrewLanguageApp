import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hebrew_language_flutter/models/generated_practice_text.dart';
import 'package:hebrew_language_flutter/models/learning_word.dart';
import 'package:hebrew_language_flutter/services/ai_context_transport.dart';
import 'package:hebrew_language_flutter/services/ai_practice_text_service.dart';

void main() {
  test('cached service returns cached texts without backend calls', () async {
    const word = LearningWord(
      wordId: 'word_book',
      hebrew: 'ספר',
      english: 'book',
      transcription: 'sefer',
      correct: 0,
      wrong: 0,
    );
    final request = AiPracticeTextRequest(words: const <LearningWord>[word]);
    final store = _MemoryAiPracticeTextCacheStore(
      <String, List<GeneratedPracticeText>>{
        request.cacheKey: const <GeneratedPracticeText>[
          GeneratedPracticeText(
            textId: 'ai_text_1',
            title: 'ספר חדש',
            hebrew: 'אני קורא ספר חדש.',
            translation: 'Я читаю нову книгу.',
            wordIds: <String>['word_book'],
          ),
        ],
      },
    );
    final backend = _FakeAiPracticeTextBackendClient();
    final service = CachedAiPracticeTextService(
      cacheStore: store,
      backendClient: backend,
    );

    final texts = await service.textsForRequest(request);

    expect(texts.single.textId, 'ai_text_1');
    expect(backend.requestedRequests, isEmpty);
  });

  test('cached service stores generated texts for missing requests', () async {
    const word = LearningWord(
      wordId: 'word_house',
      hebrew: 'בית',
      english: 'house',
      transcription: 'bayit',
      correct: 0,
      wrong: 0,
    );
    final request = AiPracticeTextRequest(words: const <LearningWord>[word]);
    final store = _MemoryAiPracticeTextCacheStore();
    final backend = _FakeAiPracticeTextBackendClient(
      generated: const <GeneratedPracticeText>[
        GeneratedPracticeText(
          textId: 'ai_text_house',
          title: 'בית קרוב',
          hebrew: 'הבית קרוב לבית הספר.',
          translation: 'Будинок близько до школи.',
          wordIds: <String>['word_house'],
        ),
      ],
    );
    final service = CachedAiPracticeTextService(
      cacheStore: store,
      backendClient: backend,
    );

    final texts = await service.textsForRequest(request);

    expect(texts.single.textId, 'ai_text_house');
    expect(store.savedTexts[request.cacheKey]?.single.textId, 'ai_text_house');
    expect(backend.requestedRequests.single.cacheKey, request.cacheKey);
  });

  test('cache key keeps the old format for Ukrainian and splits English', () {
    const word = LearningWord(
      wordId: 'word_house',
      hebrew: 'בית',
      english: 'house',
      transcription: 'bayit',
      correct: 0,
      wrong: 0,
    );
    const ukrainian = AiPracticeTextRequest(words: <LearningWord>[word]);
    const english = AiPracticeTextRequest(
      words: <LearningWord>[word],
      languageCode: 'en',
    );

    expect(ukrainian.cacheKey, 'reading_practice|adaptive|word_house|1');
    expect(english.cacheKey, 'reading_practice|adaptive|word_house|1|en');
  });

  test(
    'endpoint client sends the request and keeps only usable texts',
    () async {
      final transport = _FakeTransport(
        jsonEncode(<String, dynamic>{
          'model': 'test-model',
          'texts': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'ai_text_1',
              'title': 'A book',
              'hebrew': 'אני קורא ספר.',
              'translation': 'I am reading a book.',
              'word_ids': <String>['word_book', 'word_unknown'],
            },
            <String, dynamic>{'id': 'ai_text_empty', 'hebrew': 'ספר'},
          ],
        }),
      );
      final client = EndpointAiPracticeTextBackendClient(
        endpoint: Uri.parse('https://example.test/texts'),
        transport: transport,
      );

      final texts = await client.generateTexts(
        const AiPracticeTextRequest(
          words: <LearningWord>[_book],
          languageCode: 'en',
        ),
      );

      final payload = jsonDecode(transport.lastBody!) as Map<String, dynamic>;
      expect(payload['target_language'], 'en');
      expect((payload['words'] as List).single['translation'], 'book');
      final text = texts.single;
      expect(text.textId, 'ai_text_1');
      expect(text.wordIds, <String>['word_book']);
      expect(text.model, 'test-model');
    },
  );

  test('endpoint client skips the network for an empty word list', () async {
    final transport = _FakeTransport('{}');
    final client = EndpointAiPracticeTextBackendClient(
      endpoint: Uri.parse('https://example.test/texts'),
      transport: transport,
    );

    final texts = await client.generateTexts(
      const AiPracticeTextRequest(words: <LearningWord>[]),
    );

    expect(texts, isEmpty);
    expect(transport.lastBody, isNull);
  });
}

const LearningWord _book = LearningWord(
  wordId: 'word_book',
  hebrew: 'ספר',
  english: 'book',
  transcription: 'sefer',
  correct: 0,
  wrong: 0,
);

class _FakeTransport implements AiContextTransport {
  _FakeTransport(this.response);

  final String response;
  String? lastBody;

  @override
  Future<String> postJson({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration timeout,
  }) async {
    lastBody = body;
    return response;
  }
}

class _MemoryAiPracticeTextCacheStore implements AiPracticeTextCacheStore {
  _MemoryAiPracticeTextCacheStore([
    Map<String, List<GeneratedPracticeText>> initialTexts =
        const <String, List<GeneratedPracticeText>>{},
  ]) : savedTexts = Map<String, List<GeneratedPracticeText>>.from(initialTexts);

  Map<String, List<GeneratedPracticeText>> savedTexts;

  @override
  Future<Map<String, List<GeneratedPracticeText>>> load() async {
    return Map<String, List<GeneratedPracticeText>>.from(savedTexts);
  }

  @override
  Future<void> save(
    Map<String, List<GeneratedPracticeText>> textsByRequestKey,
  ) async {
    savedTexts = Map<String, List<GeneratedPracticeText>>.from(
      textsByRequestKey,
    );
  }
}

class _FakeAiPracticeTextBackendClient implements AiPracticeTextBackendClient {
  _FakeAiPracticeTextBackendClient({
    this.generated = const <GeneratedPracticeText>[],
  });

  final List<GeneratedPracticeText> generated;
  final List<AiPracticeTextRequest> requestedRequests =
      <AiPracticeTextRequest>[];

  @override
  Future<List<GeneratedPracticeText>> generateTexts(
    AiPracticeTextRequest request,
  ) async {
    requestedRequests.add(request);
    return generated;
  }
}
