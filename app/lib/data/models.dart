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
  final String? imageUrl;
  final bool isPhrase;

  factory WordItem.fromJson(Map<String, dynamic> j) => WordItem(
    id: j['id'] as int,
    english: j['english'] as String,
    somali: j['somali'] as String,
    example: j['example'] as String?,
    exampleSomali: j['example_somali'] as String?,
    pronunciation: j['pronunciation'] as String?,
    audioUrl: j['audio_url'] as String?,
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

class Lesson {
  const Lesson({
    required this.id,
    required this.unitId,
    required this.title,
    required this.items,
    this.isPremium = false,
  });

  final int id;
  final int unitId;
  final String title;
  final List<WordItem> items;
  final bool isPremium;

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
    id: j['id'] as int,
    unitId: j['unit_id'] as int,
    title: j['title'] as String,
    isPremium: (j['is_premium'] as bool?) ?? false,
    items: [
      for (final i in (j['items'] as List? ?? const []))
        WordItem.fromJson(i as Map<String, dynamic>),
    ],
  );
}

class Unit {
  const Unit({
    required this.id,
    required this.number,
    required this.title,
    required this.lessons,
    this.grammarTip,
  });

  final int id;
  final int number;
  final String title;
  final List<Lesson> lessons;

  /// Short grammar tip in Somali (shown from the book button).
  final String? grammarTip;

  factory Unit.fromJson(Map<String, dynamic> j) => Unit(
    id: j['id'] as int,
    number: j['number'] as int,
    title: j['title'] as String,
    grammarTip: j['grammar_tip'] as String?,
    lessons: [
      for (final l in (j['lessons'] as List? ?? const []))
        Lesson.fromJson(l as Map<String, dynamic>),
    ],
  );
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

  factory Level.fromJson(Map<String, dynamic> j) => Level(
    id: j['id'] as int,
    code: j['code'] as String,
    title: j['title'] as String,
    units: [
      for (final u in (j['units'] as List? ?? const []))
        Unit.fromJson(u as Map<String, dynamic>),
    ],
  );
}

/// Where a lesson is on the path.
enum LessonState { done, current, locked }
