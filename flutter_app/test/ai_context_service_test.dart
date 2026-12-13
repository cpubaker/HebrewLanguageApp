import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hebrew_language_flutter/models/learning_context.dart';
import 'package:hebrew_language_flutter/models/learning_word.dart';
import 'package:hebrew_language_flutter/services/ai_context_service.dart';
import 'package:hebrew_language_flutter/services/ai_context_transport.dart';

void main() {
  test(
    'cached service returns cached contexts without backend calls',
    () async {
      final store = _MemoryAiContextCacheStore(<String, List<LearningContext>>{
        'word_book': const <LearningContext>[
          LearningContext(
            contextId: 'ai_book_1',
            hebrew: 'יש ספר על השולחן.',
            translation: 'На столі є книга.',
            source: LearningContextSource.aiGenerated,
            isNew: true,
          ),
        ],
      });
      final backend = _FakeAiContextBackendClient();
      final service = CachedAiContextService(
        cacheStore: store,
        backendClient: backend,
      );

      final contexts = await service.contextsForWords(const <LearningWord>[
        LearningWord(
          wordId: 'word_book',
          hebrew: 'ספר',
          english: 'book',
          transcription: 'sefer',
          correct: 0,
          wrong: 0,
        ),
      ]);

      expect(contexts['word_book']?.single.contextId, 'ai_book_1');
      expect(backend.requestedBatches, isEmpty);
    },
  );

  test('cached service stores generated contexts for missing words', () async {
    final store = _MemoryAiContextCacheStore();
    final backend = _FakeAiContextBackendClient(
      generated: <String, List<LearningContext>>{
        'word_house': const <LearningContext>[
          LearningContext(
            contextId: 'ai_house_1',
            hebrew: 'הבית קרוב.',
            translation: 'Будинок близько.',
            source: LearningContextSource.aiGenerated,
            isNew: true,
          ),
        ],
      },
    );
    final service = CachedAiContextService(
      cacheStore: store,
      backendClient: backend,
    );

    final contexts = await service.contextsForWords(const <LearningWord>[
      LearningWord(
        wordId: 'word_house',
        hebrew: 'בית',
        english: 'house',
        transcription: 'bayit',
        correct: 0,
        wrong: 0,
      ),
    ]);

    expect(contexts['word_house']?.single.contextId, 'ai_house_1');
    expect(store.savedContexts['word_house']?.single.contextId, 'ai_house_1');
    expect(backend.requestedBatches.single.single.wordId, 'word_house');
  });

  test(
    'English request regenerates words cached only in Ukrainian and keeps both',
    () async {
      const ukrainianContext = LearningContext(
        contextId: 'ai_book_uk',
        hebrew: 'יש ספר על השולחן.',
        translation: 'На столі є книга.',
        source: LearningContextSource.aiGenerated,
      );
      const englishContext = LearningContext(
        contextId: 'ai_book_en',
        hebrew: 'אני קורא ספר.',
        translation: '',
        translationEn: 'I am reading a book.',
        source: LearningContextSource.aiGenerated,
      );
      final store = _MemoryAiContextCacheStore(<String, List<LearningContext>>{
        'word_book': const <LearningContext>[ukrainianContext],
      });
      final backend = _FakeAiContextBackendClient(
        generated: <String, List<LearningContext>>{
          'word_book': const <LearningContext>[englishContext],
        },
      );
      final service = CachedAiContextService(
        cacheStore: store,
        backendClient: backend,
      );

      final contexts = await service.contextsForWords(const <LearningWord>[
        _book,
      ], languageCode: 'en');

      expect(contexts['word_book']?.single.contextId, 'ai_book_en');
      expect(backend.requestedLanguages, <String>['en']);
      expect(
        store.savedContexts['word_book']?.map((context) => context.contextId),
        <String>['ai_book_uk', 'ai_book_en'],
      );

      final ukrainianContexts = await service.contextsForWords(
        const <LearningWord>[_book],
      );
      expect(ukrainianContexts['word_book']?.single.contextId, 'ai_book_uk');
      expect(backend.requestedLanguages, <String>['en']);
    },
  );

  test(
    'endpoint client sends the target language and parses English',
    () async {
      final transport = _FakeTransport(
        jsonEncode(<String, dynamic>{
          'model': 'test-model',
          'contexts': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'ai_ctx_1',
              'word_id': 'word_book',
              'hebrew': 'אני קורא ספר.',
              'translation': 'I am reading a book.',
            },
          ],
        }),
      );
      final client = EndpointAiContextBackendClient(
        endpoint: Uri.parse('https://example.test/contexts'),
        transport: transport,
      );

      final contexts = await client.generateContexts(const <LearningWord>[
        _book,
      ], languageCode: 'en');

      final payload = jsonDecode(transport.lastBody!) as Map<String, dynamic>;
      expect(payload['target_language'], 'en');
      expect((payload['words'] as List).single['translation'], 'book');
      final context = contexts['word_book']!.single;
      expect(context.translationEn, 'I am reading a book.');
      expect(context.translation, isEmpty);
    },
  );
}

const LearningWord _book = LearningWord(
  wordId: 'word_book',
  hebrew: 'ספר',
  english: 'book',
  ukrainian: 'книга',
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

class _MemoryAiContextCacheStore implements AiContextCacheStore {
  _MemoryAiContextCacheStore([
    Map<String, List<LearningContext>> initialContexts =
        const <String, List<LearningContext>>{},
  ]) : savedContexts = Map<String, List<LearningContext>>.from(initialContexts);

  Map<String, List<LearningContext>> savedContexts;

  @override
  Future<Map<String, List<LearningContext>>> load() async {
    return Map<String, List<LearningContext>>.from(savedContexts);
  }

  @override
  Future<void> save(Map<String, List<LearningContext>> contextsByWordId) async {
    savedContexts = Map<String, List<LearningContext>>.from(contextsByWordId);
  }
}

class _FakeAiContextBackendClient implements AiContextBackendClient {
  _FakeAiContextBackendClient({
    this.generated = const <String, List<LearningContext>>{},
  });

  final Map<String, List<LearningContext>> generated;
  final List<List<LearningWord>> requestedBatches = <List<LearningWord>>[];
  final List<String> requestedLanguages = <String>[];

  @override
  Future<Map<String, List<LearningContext>>> generateContexts(
    List<LearningWord> words, {
    String languageCode = 'uk',
  }) async {
    requestedBatches.add(words);
    requestedLanguages.add(languageCode);
    final requestedWordIds = words.map((word) => word.wordId).toSet();
    return <String, List<LearningContext>>{
      for (final entry in generated.entries)
        if (requestedWordIds.contains(entry.key)) entry.key: entry.value,
    };
  }
}
