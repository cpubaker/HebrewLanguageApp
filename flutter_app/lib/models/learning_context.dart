enum LearningContextSource { curated, aiGenerated }

class LearningContext {
  const LearningContext({
    required this.contextId,
    required this.hebrew,
    required this.translation,
    this.translationEn = '',
    this.source = LearningContextSource.curated,
    this.isNew = false,
    this.createdAt,
    this.model,
    this.promptVersion,
  });

  factory LearningContext.fromJson(Map<String, dynamic> json) {
    return LearningContext(
      contextId: json['id'] as String? ?? '',
      hebrew: json['hebrew'] as String? ?? '',
      translation: json['translation'] as String? ?? '',
      translationEn: json['translation_en'] as String? ?? '',
      source: _parseSource(json['source']),
      isNew: json['is_new'] as bool? ?? json['isNew'] as bool? ?? false,
      createdAt: json['created_at'] as String? ?? json['createdAt'] as String?,
      model: json['model'] as String?,
      promptVersion:
          json['prompt_version'] as String? ?? json['promptVersion'] as String?,
    );
  }

  final String contextId;
  final String hebrew;
  final String translation;
  final String translationEn;
  final LearningContextSource source;
  final bool isNew;
  final String? createdAt;
  final String? model;
  final String? promptVersion;

  bool get isAiGenerated => source == LearningContextSource.aiGenerated;

  /// Translation for the given UI language. `translation` is Ukrainian; other
  /// languages use `translationEn` and fall back to Ukrainian when it is empty.
  String translationFor(String languageCode) {
    if (languageCode == 'uk') {
      return translation;
    }

    final normalizedEnglish = translationEn.trim();
    return normalizedEnglish.isNotEmpty ? normalizedEnglish : translation;
  }

  /// Whether this context has its own translation for [languageCode], without
  /// falling back to another language.
  bool hasOwnTranslationFor(String languageCode) {
    final ownTranslation = languageCode == 'uk' ? translation : translationEn;
    return ownTranslation.trim().isNotEmpty;
  }

  LearningContext copyWith({
    String? contextId,
    String? hebrew,
    String? translation,
    String? translationEn,
    LearningContextSource? source,
    bool? isNew,
    String? createdAt,
    String? model,
    String? promptVersion,
  }) {
    return LearningContext(
      contextId: contextId ?? this.contextId,
      hebrew: hebrew ?? this.hebrew,
      translation: translation ?? this.translation,
      translationEn: translationEn ?? this.translationEn,
      source: source ?? this.source,
      isNew: isNew ?? this.isNew,
      createdAt: createdAt ?? this.createdAt,
      model: model ?? this.model,
      promptVersion: promptVersion ?? this.promptVersion,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': contextId,
      'hebrew': hebrew,
      'translation': translation,
      if (translationEn.isNotEmpty) 'translation_en': translationEn,
      'source': switch (source) {
        LearningContextSource.curated => 'curated',
        LearningContextSource.aiGenerated => 'ai',
      },
      'is_new': isNew,
      if (createdAt != null) 'created_at': createdAt,
      if (model != null) 'model': model,
      if (promptVersion != null) 'prompt_version': promptVersion,
    };
  }

  static LearningContextSource _parseSource(Object? value) {
    if (value is! String) {
      return LearningContextSource.curated;
    }

    return switch (value.trim().toLowerCase()) {
      'ai' ||
      'ai_generated' ||
      'aigenerated' => LearningContextSource.aiGenerated,
      _ => LearningContextSource.curated,
    };
  }
}
