/// What a child is offered and what has been collected - shared by the start
/// screen and the area screen, so that the two cannot count differently.
library;

import '../../data/db/app_database.dart';
import '../../data/repositories/stats_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../domain/lesson.dart';
import '../../domain/lesson_filter.dart';
import '../../domain/scoring.dart';

/// [lessons] after the child's filter has had its say.
List<LessonSpec> offeredLessons(
  User user,
  Iterable<LessonSpec> lessons,
  Map<String, LessonStat> stats,
) =>
    [
      for (final lesson in lessons)
        if (!hiddenByFilter(
          user.filter,
          lesson: lesson,
          stars: stats[lesson.id]?.bestStars ?? 0,
          bolts: stats[lesson.id]?.bestBolts ?? 0,
        ))
          lesson,
    ];

/// Stars collected in [lessons] - each lesson's best run counted once.
///
/// Callers pass every lesson of a group, not what the filter leaves standing:
/// hiding a finished lesson is a way of tidying the list, not of giving its
/// stars back.
int earnedStars(Iterable<LessonSpec> lessons, Map<String, LessonStat> stats) =>
    lessons.fold(0, (sum, l) => sum + (stats[l.id]?.bestStars ?? 0));

/// Bolts collected, counted like the stars.
int earnedBolts(Iterable<LessonSpec> lessons, Map<String, LessonStat> stats) =>
    lessons.fold(0, (sum, l) => sum + (stats[l.id]?.bestBolts ?? 0));

int possibleStars(Iterable<LessonSpec> lessons) => lessons.length * maxStars;
