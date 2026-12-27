import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/school_level.dart';

void main() {
  test('every level offers something', () {
    for (final level in SchoolLevel.values) {
      expect(visibleGroupsFor(level), isNotEmpty, reason: level.name);
      expect(LessonGroup.values, containsAll(visibleGroupsFor(level)));
    }
  });

  test('"everything" is the whole catalogue', () {
    expect(visibleGroupsFor(SchoolLevel.everything),
        LessonGroup.values.toSet());
  });

  test('no group is out of reach of the classes', () {
    final reached = {
      for (final level in SchoolLevel.values)
        if (level != SchoolLevel.everything) ...visibleGroupsFor(level),
    };
    expect(reached, LessonGroup.values.toSet());
  });

  test('from the first class on each year repeats the one before', () {
    const years = [
      SchoolLevel.grade1,
      SchoolLevel.grade2,
      SchoolLevel.grade3,
      SchoolLevel.grade4,
    ];
    for (var i = 1; i < years.length; i++) {
      expect(
        visibleGroupsFor(years[i])
            .intersection(visibleGroupsFor(years[i - 1])),
        isNotEmpty,
        reason: years[i].name,
      );
    }
  });
}
