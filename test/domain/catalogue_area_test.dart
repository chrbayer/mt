import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/catalogue_area.dart';
import 'package:mathe_trainer/domain/lesson.dart';

void main() {
  List<List<LessonGroup>> groupsOf(List<LessonGroup> visible) =>
      [for (final area in catalogueAreas(visible)) area.groups];

  group('areas', () {
    test('the two times table groups share one, in catalogue order', () {
      final areas = groupsOf(LessonGroup.values);
      expect(areas, hasLength(LessonGroup.values.length - 1));
      expect(
        areas,
        contains(equals(
            [LessonGroup.timesTables, LessonGroup.reverseTimesTables])),
      );
      expect([for (final a in areas) a.first.index],
          orderedEquals([for (final a in areas) a.first.index]..sort()));
    });

    test('a times table group without its partner stands alone', () {
      for (final alone in [
        LessonGroup.timesTables,
        LessonGroup.reverseTimesTables,
      ]) {
        final areas = catalogueAreas([LessonGroup.upTo10, alone]);
        expect(areas.map((a) => a.first), [LessonGroup.upTo10, alone]);
        expect(areas.last.isPaired, isFalse);
      }
    });

    test('every visible lesson is in exactly one area', () {
      // Each group on its own, all but one, and all of them.
      final cases = [
        LessonGroup.values,
        for (final g in LessonGroup.values) [g],
        for (final g in LessonGroup.values)
          LessonGroup.values.where((other) => other != g).toList(),
      ];
      for (final visible in cases) {
        final ids = [
          for (final area in catalogueAreas(visible))
            for (final lesson in area.lessons) lesson.id,
        ];
        expect(ids.toSet(), hasLength(ids.length), reason: '$visible');
        expect(
          ids.toSet(),
          {
            for (final lesson in lessonCatalog)
              if (visible.contains(lesson.group)) lesson.id,
          },
          reason: '$visible',
        );
      }
    });

    test('every group has an example of its own', () {
      for (final group in LessonGroup.values) {
        expect(lessonById(areaExampleIds[group]!).group, group,
            reason: '$group');
      }
    });

    test('the pairs hold every times table lesson, matched by the row', () {
      final pairs = tablePairs();
      for (final pair in pairs) {
        expect(pair.times.group, LessonGroup.timesTables);
        expect(pair.divide.group, LessonGroup.reverseTimesTables);
        expect(pair.divide.timesTable, pair.times.timesTable);
      }
      expect(pairs.map((p) => p.times.id).toList(),
          lessonsInGroup(LessonGroup.timesTables).map((l) => l.id).toList());
      expect(pairs.map((p) => p.divide.id).toSet(),
          lessonsInGroup(LessonGroup.reverseTimesTables).map((l) => l.id).toSet());
      expect(pairs.last.times.id, 'times_all');
      expect(pairs.last.divide.id, 'div_plain');
    });
  });

  group('recently practised', () {
    final candidates = [
      for (final id in ['add_10', 'sub_10', 'mix_10', 'times_2', 'times_5'])
        lessonById(id),
    ];
    DateTime day(int d) => DateTime(2026, 9, d);

    List<String> ids({
      Map<String, DateTime>? played,
      Set<String> excluded = const {},
      int limit = 4,
      List<LessonSpec>? from,
    }) =>
        recentLessons(
          candidates: from ?? candidates,
          lastPlayed: played ??
              {
                'add_10': day(1),
                'sub_10': day(5),
                'times_2': day(3),
                'times_5': day(4),
              },
          excluded: excluded,
          limit: limit,
        ).map((l) => l.id).toList();

    test('newest first, only what has been practised', () {
      expect(ids(), ['sub_10', 'times_5', 'times_2', 'add_10']);
    });

    test('no more than asked for', () {
      expect(ids(limit: 2), ['sub_10', 'times_5']);
    });

    test('without the excluded ones', () {
      expect(ids(excluded: {'sub_10', 'times_2'}), ['times_5', 'add_10']);
    });

    test('only out of the candidates - a hidden or filtered one is not one',
        () {
      expect(ids(from: [lessonById('add_10')]), ['add_10']);
    });

    test('a tie keeps catalogue order', () {
      expect(ids(played: {'times_2': day(1), 'add_10': day(1)}),
          ['add_10', 'times_2']);
    });

    test('nothing practised, nothing to show', () {
      expect(ids(played: {}), isEmpty);
    });
  });
}
