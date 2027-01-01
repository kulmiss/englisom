import 'dart:math';

import 'package:englisom/app.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/core/widgets/geelo.dart';
import 'package:englisom/data/content_repository.dart';
import 'package:englisom/data/models.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/data/remote/api_client.dart';
import 'package:englisom/data/sync.dart';
import 'package:englisom/features/lesson/engine.dart';
import 'package:englisom/features/lesson/lesson_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:material_ui/material_ui.dart';

import 'fake_api.dart';
import 'helpers.dart';

Map<String, dynamic> _q(
  int id,
  String type, {
  String direction = 'en_so',
  String prompt = 'Prompt',
  List<String> options = const [],
  List<String> answer = const [],
  int? item,
  String? explanation,
}) => {
  'id': id,
  'type': type,
  'direction': direction,
  'item_id': item,
  'prompt': prompt,
  'options': options,
  'answer': answer,
  'explanation_so': explanation,
  'audio_url': null,
};

/// One of each kind, as ContentPack::question() sends them.
final _all = [
  _q(
    1,
    'multiple_choice',
    prompt: 'Apple?',
    options: ['Tufaax', 'Muus'],
    answer: ['Tufaax'],
    explanation: 'Waa miro.',
  ),
  _q(
    2,
    'typing',
    direction: 'so_en',
    prompt: 'Hooyo',
    answer: ['Mother', 'Mum'],
  ),
  _q(
    3,
    'listening',
    direction: 'so_en',
    options: ['cat', 'dog'],
    answer: ['dog'],
  ),
  _q(
    4,
    'sentence_building',
    prompt: 'Waan ku faraxsanahay',
    options: ['sad', 'happy'],
    answer: ['I', 'am', 'happy'],
  ),
  _q(5, 'matching', options: ['one = kow', 'two = laba'], answer: ['x']),
];

Lesson _lesson({
  List<Map<String, dynamic>>? questions,
  int count = 12,
  int words = 4,
}) => Lesson.fromJson({
  'id': 70,
  'title_so': 'Salaan',
  'question_count': count,
  'items': [
    for (var i = 1; i <= words; i++)
      {'id': i, 'english': 'word$i', 'somali': 'eray$i'},
  ],
  'questions': questions ?? _all,
}, unitId: 7);

class _Repo implements ContentRepository {
  _Repo(this.level);
  final Level level;
  @override
  Future<Level> getLevel(String code) async => level;
}

void main() {
  test('every kind of admin question becomes a lesson step', () {
    final steps = [
      for (final e in buildExercises(_lesson(), random: Random(1)))
        if (e.quiz != null) e,
    ];
    expect(steps.length, 5);
    final choice = steps[0] as ChoiceExercise;
    expect(choice.prompt, 'Apple?');
    expect(choice.answer, 'Tufaax');
    expect(choice.options.toSet(), {'Tufaax', 'Muus'});
    expect(choice.quiz!.explanation, 'Waa miro.');
    expect(choice.wordId, isNull);
    final typing = steps[1] as TypingExercise;
    expect(typing.matches('mum') && typing.matches('Mother'), isTrue);
    expect(typing.toSomali, isFalse);
    final listen = steps[2] as ListeningExercise;
    expect(listen.spoken, 'dog');
    expect(listen.answer, 'dog');
    final sentence = steps[3] as SentenceExercise;
    expect(sentence.answer, 'I am happy');
    expect(sentence.prompt, 'Waan ku faraxsanahay');
    expect([...sentence.tiles]..sort(), ['I', 'am', 'happy', 'sad']);
    final match = steps[4] as MatchingExercise;
    expect(match.pairs.map((p) => p.somali), ['kow', 'laba']);
    expect(match.pairs.map((p) => p.id).toSet().length, 2);
  });

  test('admin questions are always in, inside the lesson length', () {
    for (final count in [3, 5, 8]) {
      final steps = buildExercises(_lesson(count: count), random: Random(2));
      final questions = steps.where((e) => e is! IntroCard);
      expect(questions.length, count);
      expect(
        questions.where((e) => e.quiz != null).length,
        count < 5 ? count : 5,
      );
    }
  });

  test('a question without a right answer is left out', () {
    final steps = buildExercises(
      _lesson(
        questions: [
          _q(1, 'multiple_choice', options: ['a', 'b']),
          _q(2, 'matching', options: ['no pairs here']),
          _q(3, 'something_new', answer: ['x']),
        ],
      ),
    );
    expect(steps.where((e) => e.quiz != null), isEmpty);
  });

  test('a lesson with only admin questions can be played', () {
    final lesson = _lesson(words: 0);
    expect(lesson.isDownloaded, isTrue);
    expect(buildExercises(lesson).length, 5);
  });

  group('playing', () {
    late FakeApi api;
    late ProviderContainer c;

    Future<void> start({
      List<Map<String, dynamic>>? questions,
      List<Map<String, dynamic>> test = const [],
    }) async {
      final level = Level(
        id: 1,
        code: 'A1',
        title: 'x',
        units: [
          Unit(
            id: 7,
            number: 1,
            title: 'x',
            passMark: 75,
            lessons: [_lesson(questions: questions)],
            test: QuizQuestion.listFrom(test),
          ),
        ],
      );
      api = FakeApi();
      c = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          contentRepositoryProvider.overrideWithValue(_Repo(level)),
        ],
      );
      addTearDown(c.dispose);
      c.read(authTokenProvider.notifier).set('token');
      await c.read(levelProvider.future);
    }

    /// Plays to the end. [right] says if the n-th question is answered right.
    Future<LessonSummary> play(int id, bool Function(int n) right) async {
      final p = lessonControllerProvider(id);
      c.listen(p, (_, _) {});
      final ctrl = c.read(p.notifier);
      var n = 0;
      while (!c.read(p).finished) {
        final ex = c.read(p).current;
        if (ex is IntroCard) {
          ctrl.markSeen();
        } else if (ex is MatchingExercise) {
          ctrl.matchingDone(right(n++) ? 0 : 5);
        } else {
          ctrl.answer(right(n++));
          ctrl.next();
        }
      }
      final s = ctrl.finish();
      await pumpEventQueue();
      await c.read(syncProvider.notifier).sync();
      return s;
    }

    Map sent() => (api.bodies['/sync']!['attempts'] as List).single as Map;

    test('answers without a word are sent without item_id', () async {
      await start();
      final s = await play(70, (_) => true);
      final answers = (sent()['answers'] as List).cast<Map>();
      expect(answers.where((a) => !a.containsKey('item_id')).length, 4);
      expect(answers.every((a) => a['correct'] == true), isTrue);
      expect(c.read(progressProvider).memory.containsKey(0), isFalse);
      // 1 point for each different word or question, and 10 at the end.
      final different = {
        for (final (i, a) in answers.indexed) a['item_id'] ?? 'q$i',
      };
      expect(s.points, different.length + 10);
    });

    test('an answer about a linked word counts for that word', () async {
      await start(
        questions: [
          _q(
            1,
            'multiple_choice',
            options: ['eray2', 'x'],
            answer: ['eray2'],
            item: 2,
          ),
        ],
      );
      final steps = buildExercises(
        _lesson(
          questions: [
            _q(1, 'typing', answer: ['eray2'], item: 2),
            // A word of another lesson: the server would not take its id.
            _q(2, 'typing', answer: ['z'], item: 999),
          ],
        ),
      );
      final own = [
        for (final e in steps)
          if (e.quiz != null) e.wordId,
      ];
      expect(own, [2, null]);
    });

    test('unit test: passed, sent once, no hearts lost', () async {
      await start(test: _all);
      final hearts = c.read(progressProvider).hearts;
      // 4 of 5 right = 80%, the pass mark is 75.
      final s = await play(unitTestLessonId(7), (n) => n != 1);
      expect(s.testPassed, isTrue);
      expect(s.points, 4);
      expect(c.read(progressProvider).passedUnits, {7});
      expect(c.read(progressProvider).hearts, hearts);
      expect(sent()['kind'], 'unit_test');
      expect(sent()['unit_id'], 7);
      expect((sent()['answers'] as List).length, 5);
    });

    test('unit test: failed, nothing is passed and no points', () async {
      await start(test: _all);
      final s = await play(unitTestLessonId(7), (n) => n < 3);
      expect(s.testPassed, isFalse);
      expect(s.points, 0);
      expect(c.read(progressProvider).passedUnits, isEmpty);
      expect((sent()['answers'] as List).length, 5);
    });

    test('many wrong answers (Plus): the right ones are still sent', () async {
      await start();
      c.read(progressProvider.notifier).state = UserProgress(
        plusUntil: DateTime(2099),
      );
      // Wrong 30 times, then right: more answers than the server takes.
      final s = await play(70, (n) => n >= 30);
      final answers = (sent()['answers'] as List).cast<Map>();
      final lesson = c
          .read(levelProvider)
          .requireValue
          .units
          .first
          .lessons
          .first;
      expect(answers.length, lesson.questionCount! * 2);
      final right = {
        for (final (i, a) in answers.indexed)
          if (a['correct'] == true) a['item_id'] ?? 'q$i',
      };
      // Every right answer the phone counted points for is sent.
      expect(s.points, right.length + 10);
    });
  });

  testWidgets('the unit test opens from the chest and can be played', (
    t,
  ) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final level = Level(
      id: 1,
      code: 'A1',
      title: 'x',
      units: [
        Unit(
          id: 7,
          number: 1,
          title: 'x',
          lessons: [_lesson()],
          // The matching game is played with taps in lesson tests.
          test: QuizQuestion.listFrom(_all.take(4).toList()),
        ),
      ],
    );
    final c = ProviderContainer(
      overrides: [
        startOnHome,
        apiClientProvider.overrideWithValue(FakeApi()),
        contentRepositoryProvider.overrideWithValue(_Repo(level)),
      ],
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EngliSomApp()),
    );
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel(So.chest));
    await t.pumpAndSettle();
    expect(find.text(So.unitTestIntro(4, 80)), findsOneWidget);
    await t.tap(find.text(So.start.toUpperCase()).last);
    await t.pumpAndSettle();

    Future<void> check() async {
      await t.pumpAndSettle();
      await t.tap(find.text(So.check.toUpperCase()));
      await t.pumpAndSettle();
      await t.tap(find.text(So.continueBtn.toUpperCase()));
      await t.pumpAndSettle();
    }

    expect(find.text('Apple?'), findsOneWidget);
    await t.tap(find.text('Tufaax'));
    await t.pumpAndSettle();
    await t.tap(find.text(So.check.toUpperCase()));
    await t.pumpAndSettle();
    expect(find.text('Waa miro.'), findsOneWidget);
    await t.tap(find.text(So.continueBtn.toUpperCase()));
    await t.pumpAndSettle();

    expect(find.text('Hooyo'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('typing-field')), 'mum');
    await check();
    await t.tap(find.text('dog'));
    await check();
    for (final w in ['I', 'am', 'happy']) {
      await t.tap(find.text(w).last);
      await t.pumpAndSettle();
    }
    await check();
    expect(find.text(So.unitTestPassed), findsOneWidget);
  });

  for (final (pick, mood) in [
    ('Tufaax', GeeloMood.cheer),
    ('Muus', GeeloMood.sad),
  ]) {
    testWidgets('Geelo looks ${mood.name} after the answer $pick', (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final level = Level(
        id: 1,
        code: 'A1',
        title: 'x',
        units: [
          Unit(
            id: 7,
            number: 1,
            title: 'x',
            lessons: [_lesson()],
            test: QuizQuestion.listFrom(_all.take(1).toList()),
          ),
        ],
      );
      final c = ProviderContainer(
        overrides: [
          startOnHome,
          apiClientProvider.overrideWithValue(FakeApi()),
          contentRepositoryProvider.overrideWithValue(_Repo(level)),
        ],
      );
      addTearDown(c.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const EngliSomApp()),
      );
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel(So.chest));
      await t.pumpAndSettle();
      await t.tap(find.text(So.start.toUpperCase()).last);
      await t.pumpAndSettle();

      GeeloMood shown() => t.widget<Geelo>(find.byType(Geelo).last).mood;
      expect(shown(), GeeloMood.happy);
      await t.tap(find.text(pick));
      await t.pumpAndSettle();
      await t.tap(find.text(So.check.toUpperCase()));
      await t.pumpAndSettle();
      expect(shown(), mood);
    });
  }
}
