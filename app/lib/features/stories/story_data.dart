import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database_provider.dart';

/// One line of a story: who says it, in English and in Somali.
class StoryLine {
  const StoryLine({required this.who, required this.en, required this.so});
  final String who;
  final String en;
  final String so;

  factory StoryLine.fromJson(Map<String, dynamic> j) => StoryLine(
    who: j['who'] as String,
    en: j['en'] as String,
    so: j['so'] as String,
  );
}

/// A question about the story, asked in Somali.
class StoryQuestion {
  const StoryQuestion({
    required this.question,
    required this.options,
    required this.answer,
  });
  final String question;
  final List<String> options;

  /// Index of the right option.
  final int answer;

  factory StoryQuestion.fromJson(Map<String, dynamic> j) => StoryQuestion(
    question: j['q_so'] as String,
    options: [for (final o in j['options'] as List) o as String],
    answer: (j['answer'] as num).toInt(),
  );
}

/// A short dialogue for reading practice.
class Story {
  const Story({
    required this.id,
    required this.title,
    required this.titleSo,
    required this.lines,
    required this.questions,
  });
  final int id;
  final String title;
  final String titleSo;
  final List<StoryLine> lines;
  final List<StoryQuestion> questions;

  factory Story.fromJson(Map<String, dynamic> j) => Story(
    id: (j['id'] as num).toInt(),
    title: j['title'] as String,
    titleSo: j['title_so'] as String,
    lines: [
      for (final l in j['lines'] as List)
        StoryLine.fromJson(l as Map<String, dynamic>),
    ],
    questions: [
      for (final q in (j['questions'] as List? ?? const []))
        StoryQuestion.fromJson(q as Map<String, dynamic>),
    ],
  );
}

/// Reads the stories file (it comes with the app, so it works offline).
List<Story> parseStories(String raw) => [
  for (final s in (jsonDecode(raw) as Map<String, dynamic>)['stories'] as List)
    Story.fromJson(s as Map<String, dynamic>),
];

final storiesProvider = FutureProvider<List<Story>>(
  (ref) async =>
      parseStories(await rootBundle.loadString('assets/stories/a1.json')),
);

/// Ids of the stories the learner finished. Kept on this phone.
class StoriesDoneNotifier extends Notifier<Set<int>> {
  static const _key = 'stories_done';

  @override
  Set<int> build() {
    final db = ref.watch(databaseProvider);
    if (db != null) {
      _load();
      listenSelf((_, next) => db.saveValue(_key, jsonEncode(next.toList())));
    }
    return const {};
  }

  Future<void> _load() async {
    final raw = await ref.read(databaseProvider)?.readValue(_key);
    if (raw == null) return;
    try {
      state = {
        ...state,
        for (final x in jsonDecode(raw) as List) (x as num).toInt(),
      };
    } on Object {
      // A broken saved copy: start empty.
    }
  }

  void markDone(int storyId) => state = {...state, storyId};
}

final storiesDoneProvider = NotifierProvider<StoriesDoneNotifier, Set<int>>(
  StoriesDoneNotifier.new,
);

/// Stories open in order: the first one, then each one after a finished one.
bool storyIsOpen(List<Story> stories, Set<int> done, int index) =>
    index == 0 || done.contains(stories[index - 1].id);
