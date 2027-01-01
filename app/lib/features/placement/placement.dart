import 'dart:math';

import '../../data/models.dart';

/// One placement question: pick the meaning of a word.
class PlacementQuestion {
  const PlacementQuestion({
    required this.item,
    required this.toSomali,
    required this.options,
  });

  final WordItem item;

  /// True: the English word is shown, the options are Somali.
  final bool toSomali;
  final List<String> options;

  String get prompt => toSomali ? item.english : item.somali;
  String get answer => toSomali ? item.somali : item.english;
}

/// The placement test. Pure Dart, so it is easy to test.
///
/// It goes unit by unit, from the first. Each unit asks [perUnit]
/// questions about its words. If the learner reaches the unit's pass mark,
/// the unit is passed and the next unit starts. The first unit they do
/// not pass ends the test: they start learning there.
class PlacementTest {
  PlacementTest(this.units, {Random? random}) : _rnd = random ?? Random();

  /// Questions per unit. With 4 options, guessing 4 of 5 right is rare.
  static const perUnit = 5;

  /// Units that can be tested: free and downloaded, in path order.
  /// A unit that cannot be tested ends the list (no skipping over it).
  static List<Unit> testable(Level level, {required bool plus}) {
    final out = <Unit>[];
    for (final u in level.units) {
      // Without Plus, Plus-only lessons are skipped (they have no words on
      // the phone); the unit is tested on its free lessons.
      final lessons = [
        for (final l in u.lessons)
          if (plus || !l.isPremium) l,
      ];
      // A question needs words to ask about and to pick from. A unit with
      // only the admin's own questions (no words) cannot be tested.
      final words = lessons.fold(0, (n, l) => n + l.items.length);
      final ok =
          lessons.isNotEmpty &&
          lessons.every((l) => l.isDownloaded) &&
          words >= 2;
      if (!ok) break;
      out.add(u);
    }
    return out;
  }

  final List<Unit> units;
  final Random _rnd;

  int _unit = 0;
  int _asked = 0;
  int _right = 0;
  final _answers = <Map<String, dynamic>>[];
  final passed = <int, List<Map<String, dynamic>>>{};
  List<PlacementQuestion> _questions = const [];
  bool _over = false;

  bool get isOver => _over || _unit >= units.length;
  Unit? get unit => isOver ? null : units[_unit];

  /// 0..1 across all units, for the progress bar.
  double get progress => units.isEmpty
      ? 1
      : ((_unit + _asked / perUnit) / units.length).clamp(0, 1);

  /// The question to show now (null when the test is over).
  PlacementQuestion? get current {
    if (isOver) return null;
    if (_asked == 0 && _questions.isEmpty) _questions = _make(units[_unit]);
    return _asked < _questions.length ? _questions[_asked] : null;
  }

  /// Saves the answer and moves on. Returns true if it was right.
  bool answer(String picked) {
    final q = current;
    if (q == null) return false;
    final ok = picked == q.answer;
    _answers.add({'item_id': q.item.id, 'correct': ok});
    _asked++;
    if (ok) _right++;
    final u = units[_unit];
    final need = (_questions.length * u.passMark / 100).ceil();
    final wrong = _asked - _right;
    if (_questions.length - wrong < need) {
      // Can no longer pass this unit: the learner starts here.
      _over = true;
    } else if (_asked >= _questions.length) {
      passed[u.id] = [..._answers];
      _unit++;
      _asked = 0;
      _right = 0;
      _answers.clear();
      _questions = const [];
    }
    return ok;
  }

  List<PlacementQuestion> _make(Unit u) {
    final words = [for (final l in u.lessons) ...l.items]..shuffle(_rnd);
    final picked = words.take(perUnit).toList();
    return [
      for (final w in picked) _question(w, words, toSomali: _rnd.nextBool()),
    ];
  }

  PlacementQuestion _question(
    WordItem w,
    List<WordItem> pool, {
    required bool toSomali,
  }) {
    String text(WordItem x) => toSomali ? x.somali : x.english;
    // Words with the same meaning (long and tall) would be right too.
    final others = {
      for (final x in pool)
        if (x.somali != w.somali && x.english != w.english) text(x),
    }.toList()..shuffle(_rnd);
    final options = [text(w), ...others.take(3)]..shuffle(_rnd);
    return PlacementQuestion(item: w, toSomali: toSomali, options: options);
  }
}
