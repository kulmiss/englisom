import 'dart:io';
import 'dart:math';

import 'package:englisom/core/pictures.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/features/lesson/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('slugs match the file names', () {
    expect(pictureSlug('orange (colour)'), 'orange-colour');
    expect(pictureSlug('TV'), 'tv');
    expect(pictureSlug('one hundred'), 'one-hundred');
    expect(pictureSlug('Mr.'), 'mr');
    expect(pictureFor('Apple'), 'assets/pictures/apple.webp');
    expect(pictureFor('Hello'), isNull);
  });

  test('the list matches the pictures folder', () {
    final files = {
      for (final f in Directory('assets/pictures').listSync())
        f.uri.pathSegments.last.replaceAll('.webp', ''),
    };
    expect(bundledPictures, files);
  });

  test('picture questions only use words that have a picture', () {
    for (final unit in mockLevel.units) {
      for (final lesson in unit.lessons) {
        final ex = buildExercises(lesson, random: Random(3));
        for (final e in ex.whereType<ChoiceExercise>()) {
          if (!e.withPictures) continue;
          expect(e.options.length, 4);
          expect(e.pictures.keys.toSet(), e.options.toSet());
          expect(pictureFor(e.item.english), isNotNull);
        }
      }
    }
    // The numbers lesson has pictures for every word.
    final numbers = mockLevel.units
        .expand((u) => u.lessons)
        .firstWhere((l) => l.items.any((w) => w.english == 'One'));
    final first = buildExercises(
      numbers,
      random: Random(1),
    ).whereType<ChoiceExercise>().first;
    expect(first.withPictures, isTrue);
  });
}
