import 'dart:math';

import '../../core/pictures.dart';
import '../../data/models.dart';

/// One step in a lesson. Pure Dart, so it is easy to test.
sealed class Exercise {
  const Exercise(this.item);

  /// The main word this step is about.
  final WordItem item;

  /// Intro cards and matching do not cost hearts.
  bool get canCostHeart => true;
}

/// "Eray cusub": shows a new word with its meaning and example.
class IntroCard extends Exercise {
  const IntroCard(super.item);
  @override
  bool get canCostHeart => false;
}

/// Multiple choice. [toSomali] = the prompt is English, options are Somali.
class ChoiceExercise extends Exercise {
  const ChoiceExercise(
    super.item, {
    required this.toSomali,
    required this.options,
    this.pictures = const {},
  });

  final bool toSomali;
  final List<String> options;

  /// Option text -> picture asset. Empty = a text-only question.
  final Map<String, String> pictures;
  bool get withPictures => pictures.isNotEmpty;

  String get prompt => toSomali ? item.english : item.somali;
  String get answer => toSomali ? item.somali : item.english;
}

/// Type the English word. Small typos are forgiven.
class TypingExercise extends Exercise {
  const TypingExercise(super.item, {required this.bank});

  /// Letter tiles for the word-bank option.
  final List<String> bank;
  String get answer => item.english;
}

/// Hear the word and pick it.
class ListeningExercise extends Exercise {
  const ListeningExercise(super.item, {required this.options});
  final List<String> options;
  String get answer => item.english;
}

/// Build the example sentence from word tiles.
class SentenceExercise extends Exercise {
  const SentenceExercise(super.item, {required this.tiles});
  final List<String> tiles;
  String get answer => item.example!;
}

/// Match English words to their Somali meaning.
class MatchingExercise extends Exercise {
  MatchingExercise(this.pairs) : super(pairs.first);
  final List<WordItem> pairs;
  @override
  bool get canCostHeart => false;
}

/// Makes the list of steps for a lesson.
/// [review] = the learner has done this lesson before (no intro cards).
List<Exercise> buildExercises(
  Lesson lesson, {
  Random? random,
  bool review = false,
  List<WordItem> extraWords = const [],
}) {
  final rnd = random ?? Random();
  final items = lesson.items;
  if (items.isEmpty) return const [];
  final pool = [...items, ...extraWords];
  final out = <Exercise>[];

  // 1. Meet each word, then answer one quick question about it.
  for (final w in items) {
    if (!review) out.add(IntroCard(w));
    out.add(_firstQuestion(w, pool, rnd));
  }

  // 2. Practice in the other direction and with other quiz types.
  final mixed = [...items]..shuffle(rnd);
  for (var i = 0; i < mixed.length; i++) {
    final w = mixed[i];
    switch (i % 4) {
      case 0:
        out.add(
          ChoiceExercise(
            w,
            toSomali: false,
            options: _options(w, pool, (x) => x.english, rnd),
          ),
        );
      case 1:
        out.add(TypingExercise(w, bank: _letterBank(w.english, rnd)));
      case 2:
        out.add(
          ListeningExercise(
            w,
            options: _options(w, pool, (x) => x.english, rnd),
          ),
        );
      case 3:
        if (w.example != null && w.example!.split(' ').length > 1) {
          out.add(SentenceExercise(w, tiles: _tiles(w.example!, rnd)));
        } else {
          out.add(TypingExercise(w, bank: _letterBank(w.english, rnd)));
        }
    }
  }

  // 3. One matching game near the end.
  if (items.length >= 3) {
    final pairs = ([...items]..shuffle(rnd)).take(4).toList();
    out.add(MatchingExercise(pairs));
  }

  // 4. Keep the lesson length the admin set (word cards do not count).
  final max = lesson.questionCount;
  if (max != null && max > 0) {
    var questions = 0;
    return [
      for (final e in out)
        if (e is IntroCard || questions++ < max) e,
    ];
  }
  return out;
}

/// The first question about a word: with pictures when the word and
/// 3 other words have one, otherwise text only.
ChoiceExercise _firstQuestion(WordItem w, List<WordItem> pool, Random rnd) {
  String? pic(WordItem x) => wordPicture(x.english, x.imageUrl);
  final picture = pic(w);
  if (picture != null) {
    final seen = {w.somali};
    final others = <WordItem>[];
    for (final x in [...pool]..shuffle(rnd)) {
      if (others.length == 3) break;
      if (pic(x) != null && seen.add(x.somali)) others.add(x);
    }
    if (others.length == 3) {
      final items = [w, ...others]..shuffle(rnd);
      return ChoiceExercise(
        w,
        toSomali: true,
        options: [for (final x in items) x.somali],
        pictures: {for (final x in items) x.somali: pic(x)!},
      );
    }
  }
  return ChoiceExercise(
    w,
    toSomali: true,
    options: _options(w, pool, (x) => x.somali, rnd),
  );
}

List<String> _options(
  WordItem w,
  List<WordItem> pool,
  String Function(WordItem) text,
  Random rnd,
) {
  final others = pool.where((x) => x.id != w.id).map(text).toSet().toList()
    ..shuffle(rnd);
  return [text(w), ...others.take(3)]..shuffle(rnd);
}

List<String> _tiles(String sentence, Random rnd) =>
    sentence.split(' ').where((t) => t.isNotEmpty).toList()..shuffle(rnd);

List<String> _letterBank(String word, Random rnd) {
  final letters = word.toLowerCase().replaceAll(' ', '').split('');
  const extra = 'aeinorst';
  final pad = [for (var i = 0; i < 3; i++) extra[rnd.nextInt(extra.length)]];
  return [...letters, ...pad]..shuffle(rnd);
}

/// Makes text easy to compare: lower case, no punctuation, single spaces.
String normalize(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r"[^\p{L}\p{N}\s']", unicode: true), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// True when [given] matches [answer], forgiving small typos.
bool typingMatches(String given, String answer) {
  final a = normalize(answer);
  final g = normalize(given);
  if (a == g) return true;
  final allowed = a.length <= 4 ? 0 : (a.length <= 8 ? 1 : 2);
  return _distance(a, g) <= allowed;
}

/// True when the answer is exactly right except for a small typo.
bool hasTypo(String given, String answer) =>
    normalize(given) != normalize(answer) && typingMatches(given, answer);

int _distance(String a, String b) {
  if (a == b) return 0;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = min(min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// Points rules (the server checks them again).
class Points {
  Points._();
  static const perCorrect = 10;
  static const perfectBonus = 20;

  /// A lesson done again earns half.
  static int forCorrect({required bool retry}) =>
      retry ? perCorrect ~/ 2 : perCorrect;
}

/// Short cheer for answers in a row (combo).
String? comboMessage(int combo) => switch (combo) {
  3 => 'Saddex sax oo xiriir ah!',
  5 => 'Shan sax oo xiriir ah! Waad ku fiican tahay!',
  10 => 'Toban xiriir ah! Geelo waa ku faanayaa!',
  _ => null,
};
