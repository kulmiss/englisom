/// Content models: Level > Unit > Lesson > Items.
/// They match the JSON the Laravel API will send (snake_case keys).
library;

enum QuizType { choice, picture, matching, typing, listening, sentence }

class WordItem {
  const WordItem({
    required this.id,
    required this.english,
    required this.somali,
    this.example,
    this.exampleSomali,
    this.pronunciation,
    this.audioUrl,
    this.audioSlowUrl,
    this.exampleAudioUrl,
    this.imageUrl,
    this.isPhrase = false,
  });

  final int id;
  final String english;
  final String somali;
  final String? example;
  final String? exampleSomali;

  /// Pronunciation written in Somali letters, e.g. "maa-dhar".
  final String? pronunciation;
  final String? audioUrl;
  final String? audioSlowUrl;

  /// The admin's recording of the example sentence.
  final String? exampleAudioUrl;
  final String? imageUrl;
  final bool isPhrase;

  /// Reads an item from the API (unit pack) JSON.
  factory WordItem.fromJson(Map<String, dynamic> j) => WordItem(
    id: (j['id'] as num).toInt(),
    english: j['english'] as String,
    somali: j['somali'] as String,
    example: (j['example_en'] ?? j['example']) as String?,
    exampleSomali: (j['example_so'] ?? j['example_somali']) as String?,
    pronunciation: (j['pronunciation_so'] ?? j['pronunciation']) as String?,
    audioUrl: j['audio_url'] as String?,
    audioSlowUrl: j['audio_slow_url'] as String?,
    exampleAudioUrl: j['example_audio_url'] as String?,
    imageUrl: j['image_url'] as String?,
    isPhrase: (j['type'] as String?) == 'phrase',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'english': english,
    'somali': somali,
    'example': example,
    'example_somali': exampleSomali,
    'pronunciation': pronunciation,
    'audio_url': audioUrl,
    'image_url': imageUrl,
    'type': isPhrase ? 'phrase' : 'word',
  };
}

/// A question the admin wrote in the panel, for a lesson or a unit test.
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.type,
    required this.toSomali,
    required this.prompt,
    required this.answers,
    this.options = const [],
    this.itemId,
    this.explanation,
    this.audioUrl,
  });

  final int id;

  /// multiple_choice, matching, typing, listening or sentence_building.
  final String type;

  /// True: English to Somali.
  final bool toSomali;
  final String prompt;
  final List<String> options;

  /// Every accepted answer (typing), or the words in order (sentence).
  final List<String> answers;

  /// The word this question is about, if the admin picked one.
  final int? itemId;

  /// Shown after the answer (Somali).
  final String? explanation;
  final String? audioUrl;

  factory QuizQuestion.fromJson(Map<String, dynamic> j) {
    List<String> texts(Object? v) => [
      for (final x in (v is List ? v : const []))
        if ('$x'.trim().isNotEmpty) '$x'.trim(),
    ];
    final explanation = (j['explanation_so'] as String?)?.trim() ?? '';
    return QuizQuestion(
      id: (j['id'] as num).toInt(),
      type: '${j['type']}',
      toSomali: j['direction'] != 'so_en',
      prompt: '${j['prompt'] ?? ''}'.trim(),
      options: texts(j['options']),
      answers: texts(j['answer']),
      itemId: (j['item_id'] as num?)?.toInt(),
      explanation: explanation.isEmpty ? null : explanation,
      audioUrl: j['audio_url'] as String?,
    );
  }

  static List<QuizQuestion> listFrom(Object? json) => [
    for (final q in (json is List ? json : const []))
      QuizQuestion.fromJson(q as Map<String, dynamic>),
  ];
}

class Lesson {
  const Lesson({
    required this.id,
    required this.unitId,
    required this.title,
    required this.items,
    this.questions = const [],
    this.titleEnglish,
    this.isPremium = false,
    this.questionCount,
  });

  final int id;
  final int unitId;
  final String title;

  /// The English name, shown small under the Somali one.
  final String? titleEnglish;
  final List<WordItem> items;

  /// Extra questions from the admin panel.
  final List<QuizQuestion> questions;
  final bool isPremium;

  /// How many questions the admin wants in this lesson (null = all).
  final int? questionCount;

  /// [unitId] is given when the lesson comes inside a unit pack.
  /// [unitIsPremium]: every lesson of a Plus-only unit is Plus-only too.
  factory Lesson.fromJson(
    Map<String, dynamic> j, {
    int? unitId,
    bool unitIsPremium = false,
  }) => Lesson(
    id: (j['id'] as num).toInt(),
    unitId: unitId ?? (j['unit_id'] as num).toInt(),
    title: (j['title_so'] ?? j['title']) as String,
    titleEnglish: j['title_so'] == null ? null : j['title'] as String?,
    isPremium: unitIsPremium || ((j['is_premium'] as bool?) ?? false),
    questionCount: (j['question_count'] as num?)?.toInt(),
    items: [
      for (final i in (j['items'] as List? ?? const []))
        WordItem.fromJson(i as Map<String, dynamic>),
    ],
    questions: QuizQuestion.listFrom(j['questions']),
  );

  /// False when the unit pack is not downloaded yet.
  bool get isDownloaded => items.isNotEmpty || questions.isNotEmpty;
}

class Unit {
  const Unit({
    required this.id,
    required this.number,
    required this.title,
    required this.lessons,
    this.grammarTip,
    this.packVersion,
    this.passMark = 80,
    this.test = const [],
  });

  final int id;
  final int number;
  final String title;
  final List<Lesson> lessons;

  /// Short grammar tip in Somali (shown from the book button).
  final String? grammarTip;

  /// Changes when the admin changes this unit (from GET /course).
  final String? packVersion;

  /// Percent needed to pass this unit's test (skip the unit).
  final int passMark;

  /// The questions of the unit test (empty = this unit has no test).
  final List<QuizQuestion> test;

  factory Unit.fromJson(Map<String, dynamic> j, {int? number}) {
    final id = (j['id'] as num).toInt();
    return Unit(
      id: id,
      number: number ?? (j['number'] as num?)?.toInt() ?? 1,
      title: (j['title_so'] ?? j['title']) as String,
      grammarTip: (j['grammar_tip_so'] ?? j['grammar_tip']) as String?,
      packVersion: j['pack_version'] as String?,
      passMark: (j['pass_mark'] as num?)?.toInt() ?? 80,
      test: QuizQuestion.listFrom(j['unit_test']),
      lessons: [
        for (final l in (j['lessons'] as List? ?? const []))
          Lesson.fromJson(
            l as Map<String, dynamic>,
            unitId: id,
            unitIsPremium: (j['is_premium'] as bool?) ?? false,
          ),
      ],
    );
  }
}

class Level {
  const Level({
    required this.id,
    required this.code,
    required this.title,
    required this.units,
  });

  final int id;

  /// CEFR code, e.g. "A1".
  final String code;
  final String title;
  final List<Unit> units;

  /// Reads one level from GET /course.
  factory Level.fromJson(Map<String, dynamic> j) {
    final units = j['units'] as List? ?? const [];
    return Level(
      id: (j['id'] as num).toInt(),
      code: j['code'] as String,
      title: (j['title_so'] ?? j['title']) as String,
      units: [
        for (var i = 0; i < units.length; i++)
          Unit.fromJson(units[i] as Map<String, dynamic>, number: i + 1),
      ],
    );
  }

  Level withUnits(List<Unit> units) =>
      Level(id: id, code: code, title: title, units: units);
}

/// Where a lesson is on the path.
enum LessonState { done, current, locked }
