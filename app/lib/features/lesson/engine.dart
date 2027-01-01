import 'dart:math';

import '../../core/pictures.dart';
import '../../data/models.dart';

/// One step in a lesson. Pure Dart, so it is easy to test.
sealed class Exercise {
  const Exercise(this.item, {this.quiz});

  /// The main word this step is about.
  final WordItem item;

  /// The admin's question this step comes from (null = made by the app).
  final QuizQuestion? quiz;

  /// The word to remember this answer for. Null when the admin's question
  /// is not about one word of this lesson.
  int? get wordId => item.id > 0 ? item.id : null;

  /// Points are given once for each of these.
  Object get pointsKey => wordId ?? 'q${quiz?.id}';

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
    super.quiz,
    this._answer,
  });

  final String? _answer;
  final bool toSomali;
  final List<String> options;

  /// Option text -> picture asset. Empty = a text-only question.
  final Map<String, String> pictures;
  bool get withPictures => pictures.isNotEmpty;

  String get prompt => quiz?.prompt ?? (toSomali ? item.english : item.somali);
  String get answer => _answer ?? (toSomali ? item.somali : item.english);
}

/// Type the word. Small typos are forgiven.
class TypingExercise extends Exercise {
  const TypingExercise(
    super.item, {
    required this.bank,
    required this.accepted,
    this.toSomali = false,
    super.quiz,
  });

  /// Letter tiles for the word-bank option.
  final List<String> bank;

  /// Every right answer, the main one first. Two English words can have the
  /// same meaning (long and tall are both "dheer"): both are right.
  final List<String> accepted;

  /// True: the answer is typed in Somali.
  final bool toSomali;

  String get prompt => quiz?.prompt ?? item.somali;
  String get answer => accepted.first;

  bool matches(String given) => accepted.any((a) => typingMatches(given, a));

  /// Right, but only because a small typo was forgiven.
  bool isTypo(String given) =>
      matches(given) && accepted.every((a) => !_same(given, a));
}

/// Hear the word and pick it.
class ListeningExercise extends Exercise {
  const ListeningExercise(
    super.item, {
    required this.options,
    super.quiz,
    this._answer,
    this._spoken,
  });
  final List<String> options;
  final String? _answer;
  final String? _spoken;
  String get answer => _answer ?? item.english;

  /// What the phone's voice says when there is no recorded audio.
  String get spoken => _spoken ?? item.english;
}

/// Build the example sentence from word tiles.
class SentenceExercise extends Exercise {
  const SentenceExercise(
    super.item, {
    required this.tiles,
    super.quiz,
    this._answer,
  });
  final List<String> tiles;
  final String? _answer;
  String get prompt => quiz?.prompt ?? item.exampleSomali ?? '';
  String get answer => _answer ?? item.example!;
}

/// Match English words to their Somali meaning.
class MatchingExercise extends Exercise {
  MatchingExercise(this.pairs, {super.quiz}) : super(pairs.first);
  final List<WordItem> pairs;
  @override
  bool get canCostHeart => false;
}

/// Makes the list of steps for a lesson.
/// [review] = the learner has done this lesson before (no intro cards).
/// The admin's own questions are always in, inside the lesson length.
List<Exercise> buildExercises(
  Lesson lesson, {
  Random? random,
  bool review = false,
  List<WordItem> extraWords = const [],
}) {
  final rnd = random ?? Random();
  final items = lesson.items;
  final pool = [...items, ...extraWords];
  final quizzes = [for (final q in lesson.questions) ?_fromAdmin(q, pool, rnd)];
  if (items.isEmpty) return quizzes;
  final out = <Exercise>[];

  // 1. Meet each word, then answer one quick question about it.
  for (final w in items) {
    if (!review) out.add(IntroCard(w));
    out.add(_firstQuestion(w, pool, rnd));
  }

  // 2. The admin's questions, when every word has been met.
  out.addAll(quizzes);

  // 3. Practice in the other direction and with other quiz types.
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
        out.add(_typing(w, pool, rnd));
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
          out.add(_typing(w, pool, rnd));
        }
    }
  }

  // 4. One matching game near the end.
  final pairs = _distinctPairs([...items]..shuffle(rnd)).take(4).toList();
  if (pairs.length >= 3) out.add(MatchingExercise(pairs));

  // 5. Keep the lesson length the admin set (word cards do not count).
  final max = lesson.questionCount;
  if (max != null && max > 0) {
    var own = 0;
    var made = 0;
    final forMade = max - quizzes.length;
    return [
      for (final e in out)
        if (e is IntroCard || (e.quiz != null ? own++ < max : made++ < forMade))
          e,
    ];
  }
  return out;
}

/// Turns an admin question into a lesson step. Null when it cannot be
/// answered (for example no right answer was filled in).
Exercise? _fromAdmin(QuizQuestion q, List<WordItem> pool, Random rnd) {
  if (q.type == 'matching') {
    final pairs = _adminPairs(q);
    return pairs.length < 2 ? null : MatchingExercise(pairs, quiz: q);
  }
  if (q.answers.isEmpty) return null;
  final word = pool.where((w) => w.id == q.itemId).firstOrNull;
  final answer = q.answers.first;
  final item =
      word ??
      WordItem(
        id: 0,
        english: q.toSomali ? q.prompt : answer,
        somali: q.toSomali ? answer : q.prompt,
      );
  switch (q.type) {
    case 'multiple_choice':
    case 'listening':
      final options = _adminOptions(q, answer, pool, rnd);
      if (options.length < 2) return null;
      return q.type == 'listening'
          ? ListeningExercise(
              item,
              options: options,
              quiz: q,
              answer: answer,
              spoken: word?.english ?? (q.toSomali ? q.prompt : answer),
            )
          : ChoiceExercise(
              item,
              toSomali: q.toSomali,
              options: options,
              quiz: q,
              answer: answer,
            );
    case 'typing':
      return TypingExercise(
        item,
        bank: _letterBank(answer, rnd),
        accepted: q.answers,
        toSomali: q.toSomali,
        quiz: q,
      );
    case 'sentence_building':
      final words = _words(q.answers.join(' '));
      // Extra choices that are not in the sentence are wrong tiles.
      final right = {for (final w in words) normalize(w)};
      final wrong = [
        for (final o in q.options)
          for (final w in _words(o))
            if (right.add(normalize(w))) w,
      ];
      return SentenceExercise(
        item,
        tiles: [...words, ...wrong]..shuffle(rnd),
        quiz: q,
        answer: words.join(' '),
      );
  }
  return null;
}

/// The admin's choices with the right answer in them once. When only the
/// answer was filled in, other words of the lesson are added.
List<String> _adminOptions(
  QuizQuestion q,
  String answer,
  List<WordItem> pool,
  Random rnd,
) {
  final seen = {_key(answer)};
  final others = [
    for (final o in q.options)
      if (seen.add(_key(o))) o,
  ];
  if (others.isEmpty) {
    final texts = [for (final w in pool) q.toSomali ? w.somali : w.english]
      ..shuffle(rnd);
    others.addAll(texts.where((t) => seen.add(_key(t))).take(3));
  }
  return [answer, ...others]..shuffle(rnd);
}

/// Reads "English = Somali" pairs. They get ids below 0: they are not
/// words of the lesson.
List<WordItem> _adminPairs(QuizQuestion q) {
  List<WordItem> read(List<String> lines) {
    final out = <WordItem>[];
    for (final line in lines) {
      final i = line.indexOf('=');
      if (i < 0) continue;
      final english = line.substring(0, i).trim();
      final somali = line.substring(i + 1).trim();
      if (english.isEmpty || somali.isEmpty) continue;
      out.add(WordItem(id: -out.length - 1, english: english, somali: somali));
    }
    return _distinctPairs(out);
  }

  final pairs = read(q.options);
  return pairs.length >= 2 ? pairs : read(q.answers);
}

/// Leaves out words that look the same as another one on either side, so
/// each tile has only one right partner.
List<WordItem> _distinctPairs(List<WordItem> words) {
  final english = <String>{};
  final somali = <String>{};
  return [
    for (final w in words)
      if (!english.contains(normalize(w.english)) &&
          !somali.contains(normalize(w.somali)) &&
          english.add(normalize(w.english)) &&
          somali.add(normalize(w.somali)))
        w,
  ];
}

TypingExercise _typing(WordItem w, List<WordItem> pool, Random rnd) =>
    TypingExercise(
      w,
      bank: _letterBank(w.english, rnd),
      accepted: {
        w.english,
        for (final x in pool)
          if (_same(x.somali, w.somali)) x.english,
      }.toList(),
    );

/// True when [x] would also be a right answer in a question about [w].
bool _means(WordItem x, WordItem w) =>
    _same(x.somali, w.somali) || _same(x.english, w.english);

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
      if (pic(x) == null || _means(x, w)) continue;
      if (seen.add(x.somali)) others.add(x);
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
  final others = {
    for (final x in pool)
      if (x.id != w.id && !_means(x, w)) text(x),
  }.toList()..shuffle(rnd);
  return [text(w), ...others.take(3)]..shuffle(rnd);
}

List<String> _tiles(String sentence, Random rnd) =>
    _words(sentence)..shuffle(rnd);

List<String> _words(String text) =>
    text.split(' ').where((t) => t.isNotEmpty).toList();

List<String> _letterBank(String word, Random rnd) {
  final letters = word.toLowerCase().replaceAll(' ', '').split('');
  const extra = 'aeinorst';
  final pad = [for (var i = 0; i < 3; i++) extra[rnd.nextInt(extra.length)]];
  return [...letters, ...pad]..shuffle(rnd);
}

/// Makes text easy to compare: lower case, no punctuation, single spaces.
String normalize(String s) => s
    .toLowerCase()
    // Many phone keyboards type a curly apostrophe: "I’m" is "I'm".
    .replaceAll(RegExp('[\u2018\u2019\u02BC\u0060\u00B4]'), "'")
    .replaceAll(RegExp(r"[^\p{L}\p{N}\s']", unicode: true), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// True when [given] matches [answer], forgiving small typos.
bool typingMatches(String given, String answer) {
  if (_same(given, answer)) return true;
  final a = normalize(answer);
  final g = normalize(given);
  final allowed = a.length <= 4 ? 0 : (a.length <= 8 ? 1 : 2);
  return _distance(a, g) <= allowed;
}

/// [normalize], but keeps an answer that is only a sign, like "?".
String _key(String s) {
  final n = normalize(s);
  return n.isEmpty ? s.trim() : n;
}

/// The same text, whatever the case, punctuation and spaces (the letter
/// tiles have no space).
bool _same(String a, String b) =>
    normalize(a).replaceAll(' ', '') == normalize(b).replaceAll(' ', '');

/// True when the answer is exactly right except for a small typo.
bool hasTypo(String given, String answer) =>
    !_same(given, answer) && typingMatches(given, answer);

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

/// Short cheer for answers in a row (combo).
String? comboMessage(int combo) => switch (combo) {
  3 => 'Saddex sax oo xiriir ah!',
  5 => 'Shan sax oo xiriir ah! Waad ku fiican tahay!',
  10 => 'Toban xiriir ah! Geelo waa ku faanayaa!',
  _ => null,
};
