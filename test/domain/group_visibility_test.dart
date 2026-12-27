import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/group_visibility.dart';
import 'package:mathe_trainer/domain/lesson.dart';

/// A group added in a later version must not simply turn up everywhere: a
/// child working in "Bis 20" has no business being handed "Einmaleins
/// rückwärts" because the catalogue grew somewhere above them.
void main() {
  /// Every group except the ones named - the shape "this profile's setting
  /// has seen everything but these" takes, which is what makes them new.
  Set<LessonGroup> allBut(List<LessonGroup> newOnes) =>
      LessonGroup.values.toSet()..removeAll(newOnes);

  group('groups the setting has seen', () {
    test('are shown unless they were switched off', () {
      final visible = visibleGroups(
        hidden: {LessonGroup.upTo1000},
        known: LessonGroup.values.toSet(),
      );
      expect(visible, isNot(contains(LessonGroup.upTo1000)));
      expect(visible, contains(LessonGroup.upTo100));
      expect(visible, hasLength(LessonGroup.values.length - 1));
    });
  });

  group('a group the setting has never seen', () {
    test('comes along when it borders one the child already has', () {
      // Working with thousands is on, and the times tables sit right next
      // to it.
      final visible = visibleGroups(
        hidden: const {},
        known: allBut([LessonGroup.timesTables]),
      );
      expect(visible, contains(LessonGroup.timesTables));
    });

    test('stays away when both its neighbours are switched off', () {
      final visible = visibleGroups(
        hidden: {LessonGroup.withThousands, LessonGroup.reverseTimesTables},
        known: allBut([LessonGroup.timesTables]),
      );
      expect(visible, isNot(contains(LessonGroup.timesTables)));
      // And it really is only that one group that is missing.
      expect(visible, contains(LessonGroup.upTo100));
      expect(visible, contains(LessonGroup.timesAndDivision));
    });

    test('at the very front has only the one neighbour to go by', () {
      expect(
        visibleGroups(
          hidden: {LessonGroup.upTo10},
          known: allBut([LessonGroup.firstSteps]),
        ),
        isNot(contains(LessonGroup.firstSteps)),
      );
      expect(
        visibleGroups(
          hidden: const {},
          known: allBut([LessonGroup.firstSteps]),
        ),
        contains(LessonGroup.firstSteps),
      );
    });

    test('does not ride in behind another new one', () {
      // Two groups arrive at once. The later one borders something the child
      // has and comes along; the earlier one borders only its hidden
      // neighbour and its brand-new one, and stays away.
      final visible = visibleGroups(
        hidden: {LessonGroup.withThousands},
        known: allBut([LessonGroup.timesTables, LessonGroup.reverseTimesTables]),
      );
      expect(visible, contains(LessonGroup.reverseTimesTables));
      expect(visible, isNot(contains(LessonGroup.timesTables)));
    });
  });

  test('a setting from before the rule existed knows everything', () {
    // Empty is what a profile written before the column says. Read as "no
    // group is known" it would hide the whole catalogue from that child.
    expect(
      visibleGroups(hidden: const {}, known: const {}),
      LessonGroup.values,
    );
    expect(
      visibleGroups(hidden: {LessonGroup.upTo20}, known: const {}),
      LessonGroup.values.where((g) => g != LessonGroup.upTo20),
    );
  });

  test('names survive a round trip, and an unknown one is skipped', () {
    const some = {LessonGroup.upTo20, LessonGroup.everyday};
    expect(groupsByName(groupNames(some)), some);
    // A name from a newer version, read by an older one.
    expect(groupsByName('upTo20,bruchrechnen'), {LessonGroup.upTo20});
    expect(groupsByName(''), isEmpty);
  });

  test('the written order is the catalogue order, whatever went in', () {
    expect(
      groupNames({LessonGroup.everyday, LessonGroup.firstSteps}),
      'firstSteps,everyday',
    );
  });


  group('rounding and measures arriving', () {
    final ten = groupsByName(groupNamesBeforeRounding);

    test('the frozen list is the ten groups of that time', () {
      expect(ten, hasLength(10));
      expect(ten, isNot(contains(LessonGroup.rounding)));
      expect(ten, isNot(contains(LessonGroup.measures)));
    });

    test('a child working up to 1000 gets rounding', () {
      final visible = visibleGroups(
        hidden: ten.difference({LessonGroup.upTo1000}),
        known: ten,
      );
      expect(visible, contains(LessonGroup.rounding));
      expect(visible, isNot(contains(LessonGroup.measures)));
    });

    test('a child at the beginning gets neither', () {
      final visible = visibleGroups(
        hidden: ten.difference({LessonGroup.firstSteps, LessonGroup.upTo10}),
        known: ten,
      );
      expect(visible, [LessonGroup.firstSteps, LessonGroup.upTo10]);
    });

    test('measures come along with time and money', () {
      final visible = visibleGroups(
        hidden: ten.difference({LessonGroup.everyday}),
        known: ten,
      );
      expect(visible,
          [LessonGroup.everyday, LessonGroup.money, LessonGroup.measures]);
    });
  });

  // The money lessons moved out of "time and money" into a group of their own.
  group('money split off from everyday', () {
    final before = LessonGroup.values.toSet()..remove(LessonGroup.money);

    test('a child who had the money lessons keeps them', () {
      final visible = visibleGroups(
        hidden: before.difference({LessonGroup.everyday}),
        known: before,
      );
      expect(visible, [LessonGroup.everyday, LessonGroup.money]);
    });

    test('a child without them does not get them', () {
      final visible = visibleGroups(
        hidden: {LessonGroup.everyday, LessonGroup.measures},
        known: before,
      );
      expect(visible, isNot(contains(LessonGroup.money)));
    });

    test('not even by working next door', () {
      final visible = visibleGroups(
        hidden: before.difference({LessonGroup.measures}),
        known: before,
      );
      expect(visible, [LessonGroup.measures]);
    });

    test('every catalogue of 2.20 keeps exactly its money lessons', () {
      final old = before.toList();
      for (var mask = 0; mask < 1 << old.length; mask++) {
        final hidden = {
          for (var i = 0; i < old.length; i++)
            if (mask & (1 << i) != 0) old[i],
        };
        final visible = visibleGroups(hidden: hidden, known: before);
        expect(visible.contains(LessonGroup.money),
            !hidden.contains(LessonGroup.everyday),
            reason: '$hidden');
        expect(visible.where((g) => g != LessonGroup.money),
            old.where((g) => !hidden.contains(g)));
      }
    });

    test('a moved lesson can be assigned to whoever sees it', () {
      final offered = assignableLessons(
        visible: visibleGroups(
          hidden: before.difference({LessonGroup.everyday}),
          known: before,
        ).toSet(),
      );
      expect(offered.map((l) => l.id), contains('money_add'));
    });
  });

  group('lessons a parent can assign', () {
    test('only come from areas the child actually has', () {
      final offered = assignableLessons(
        visible: {LessonGroup.upTo20, LessonGroup.upTo100},
      );
      expect(offered.map((l) => l.group).toSet(),
          {LessonGroup.upTo20, LessonGroup.upTo100});
      expect(offered, isNotEmpty);
    });

    test('a lesson already in the assignment stays, group switched off or not',
        () {
      // The group was switched off after the assignment was made. Hiding the
      // line now would leave a parent unable to take it out again.
      final offered = assignableLessons(
        visible: {LessonGroup.upTo20},
        alreadyChosen: {'clock_half'},
      );
      expect(offered.map((l) => l.id), contains('clock_half'));
      expect(
        offered.where((l) => l.group == LessonGroup.everyday).map((l) => l.id),
        ['clock_half'],
      );
    });

    test('with every area on, the whole catalogue is on offer', () {
      expect(
        assignableLessons(visible: LessonGroup.values.toSet()),
        hasLength(lessonCatalog.length),
      );
    });

    test('with nothing on and nothing chosen, there is nothing to assign', () {
      expect(assignableLessons(visible: const {}), isEmpty);
    });

    test('the catalogue order is kept', () {
      final offered = assignableLessons(visible: LessonGroup.values.toSet());
      expect(offered.map((l) => l.id).toList(),
          lessonCatalog.map((l) => l.id).toList());
    });
  });
}
