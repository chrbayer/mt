/// How the catalogue is put on screen: groups shown as areas, and the
/// lessons practised last. No Flutter dependency.
///
/// An area is a matter of display only. What is stored, unlocked and counted
/// stays the [LessonGroup].
library;

import 'lesson.dart';

/// One card on the start screen: one group, or several that belong together.
class CatalogueArea {
  /// In catalogue order, never empty. The first names and colours the area.
  final List<LessonGroup> groups;

  CatalogueArea(List<LessonGroup> groups) : groups = List.unmodifiable(groups);

  LessonGroup get first => groups.first;

  /// The times tables forwards and backwards, side by side.
  bool get isPaired => groups.length > 1;

  /// Every lesson of the area, whatever a filter would leave standing.
  List<LessonSpec> get lessons =>
      [for (final group in groups) ...lessonsInGroup(group)];
}

/// Groups that share an area when both are on.
const _together = [LessonGroup.timesTables, LessonGroup.reverseTimesTables];

/// The areas for the groups a child sees, in catalogue order. A group whose
/// partner is switched off stands alone.
List<CatalogueArea> catalogueAreas(List<LessonGroup> visible) {
  final paired = _together.every(visible.contains);
  return [
    for (final group in LessonGroup.values)
      if (visible.contains(group))
        if (!paired || !_together.contains(group))
          CatalogueArea([group])
        else if (group == _together.first)
          CatalogueArea(_together),
  ];
}

/// The lesson whose example stands for a group on its area card.
const areaExampleIds = <LessonGroup, String>{
  LessonGroup.firstSteps: 'bees_add',
  LessonGroup.upTo10: 'add_10',
  LessonGroup.upTo20: 'add_20_carry',
  LessonGroup.upTo100: 'add_100_carry',
  LessonGroup.upTo1000: 'add_1000_carry',
  LessonGroup.rounding: 'round_to_tens',
  LessonGroup.written: 'written_add_two',
  LessonGroup.withThousands: 'round_thousands',
  LessonGroup.timesTables: 'times_7',
  LessonGroup.reverseTimesTables: 'div_by_7',
  LessonGroup.timesAndDivision: 'div_remainder',
  LessonGroup.writtenMulDiv: 'written_mul_more',
  LessonGroup.everyday: 'clock_quarter',
  LessonGroup.money: 'money_compose',
  LessonGroup.measures: 'length_m_cm',
};

/// A times table row in both directions. `null` rows are the mixed lessons.
typedef TablePair = ({LessonSpec times, LessonSpec divide});

/// The rows of the combined times tables area, in the order they are taught.
/// Matched by the row drilled, not by position in the list.
List<TablePair> tablePairs() {
  final backwards = lessonsInGroup(LessonGroup.reverseTimesTables);
  return [
    for (final times in lessonsInGroup(LessonGroup.timesTables))
      (
        times: times,
        divide: backwards.firstWhere((l) => l.timesTable == times.timesTable),
      ),
  ];
}

/// The lessons practised last, newest first, out of [candidates] - what the
/// child is offered anyway - without the [excluded] ids, at most [limit].
List<LessonSpec> recentLessons({
  required List<LessonSpec> candidates,
  required Map<String, DateTime> lastPlayed,
  required Set<String> excluded,
  required int limit,
}) {
  final practised = [
    for (final (index, lesson) in candidates.indexed)
      if (lastPlayed.containsKey(lesson.id) && !excluded.contains(lesson.id))
        (index: index, lesson: lesson),
  ]..sort((x, y) {
      final byTime =
          lastPlayed[y.lesson.id]!.compareTo(lastPlayed[x.lesson.id]!);
      return byTime != 0 ? byTime : x.index.compareTo(y.index);
    });
  return [for (final entry in practised.take(limit)) entry.lesson];
}
