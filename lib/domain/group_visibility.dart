/// Which lesson groups a child is offered. No Flutter dependency.
library;

import 'lesson.dart';

/// Works out the groups a child sees from the two things that are stored:
/// which groups a parent switched **off**, and which groups that decision
/// had in front of it at the time.
///
/// A group the decision has seen is simply on unless it was switched off.
/// A group it has **not** seen is new - the app has gained it in an update
/// since a parent last looked - and then it is only switched on if it
/// **borders** a group this child already has.
///
/// The enum runs from the first steps up to a thousand and on through the
/// times tables, so neighbours are neighbours in difficulty too. A child who
/// is working in "Bis 20" should be offered "Bis 100" when it appears; the
/// same child should not silently be handed "Einmaleins rückwärts" because
/// the catalogue grew somewhere far above them.
///
/// Bordering is measured against the **known** groups only, never against
/// another new one. Two groups added at once would otherwise let the first
/// one drag the second in behind it, and a chain like that reaches places
/// nobody chose.
///
/// A group **split off** from another is not new in that sense: its lessons
/// were there before, under the other name. It is on exactly when the group it
/// came from is, and for bordering the two stand in the same place - so a
/// child neither loses the lessons nor gets them for working next door, and
/// whatever bordered the old group still does.
///
/// An empty [known] means every group is known. That is the reading a
/// profile written before this rule existed needs - and the only safe one,
/// since the alternative would hide the entire catalogue from a child whose
/// backup simply predates the column.
List<LessonGroup> visibleGroups({
  required Set<LessonGroup> hidden,
  required Set<LessonGroup> known,
}) {
  final seen = known.isEmpty ? LessonGroup.values.toSet() : known;
  final onAlready = {
    for (final group in seen)
      if (!hidden.contains(group)) group,
  };

  int place(LessonGroup group) => LessonGroup.values
      .take(group.index + 1)
      .where((g) => !splitOff.containsKey(g))
      .length;

  bool bordersSomethingOn(LessonGroup group) {
    final origin = splitOff[group];
    if (origin != null && seen.contains(origin)) {
      return onAlready.contains(origin);
    }
    return onAlready
        .any((other) => (place(other) - place(group)).abs() == 1);
  }

  return [
    for (final group in LessonGroup.values)
      if (seen.contains(group)
          ? !hidden.contains(group)
          : bordersSomethingOn(group))
        group,
  ];
}

/// Groups that took lessons with them out of another group.
const splitOff = {LessonGroup.money: LessonGroup.everyday};

/// Reads a stored comma-separated list of group names.
///
/// Names this version no longer has are skipped rather than rejected, the
/// same caution [LessonGroup] names get everywhere: a downgrade must not
/// destroy the setting.
Set<LessonGroup> groupsByName(String names) => {
      for (final name in names.split(','))
        for (final group in LessonGroup.values)
          if (group.name == name) group,
    };

/// Writes a set back, always in enum order so the stored string is stable
/// and two equal settings compare equal.
String groupNames(Set<LessonGroup> groups) =>
    LessonGroup.values.where(groups.contains).map((g) => g.name).join(',');

/// Every group this version has, for the moment a decision is written down:
/// whatever a parent has just looked at, they have seen all of it.
String get allGroupNames => groupNames(LessonGroup.values.toSet());

/// The lessons a parent can put into an assignment for one child.
///
/// Only the areas the child actually has: a lesson from a switched-off group
/// cannot be practised, so assigning it would set a task nobody can finish.
///
/// What is **already in the assignment** stays in the list, whatever group it
/// belongs to. A group can be switched off after the fact, and a parent has
/// to be able to see what was assigned - and to take it out again, which is
/// impossible for a line that is not there.
List<LessonSpec> assignableLessons({
  required Set<LessonGroup> visible,
  Set<String> alreadyChosen = const {},
}) =>
    [
      for (final lesson in lessonCatalog)
        if (visible.contains(lesson.group) || alreadyChosen.contains(lesson.id))
          lesson
    ];

/// The groups there were before rounding and measures were added, written the
/// way `users.known_groups` stores them.
///
/// Literal and **never extended**: it stands for the catalogue a setting from
/// that time was decided against. Writing the current [allGroupNames] for
/// such a setting would mark every later group as known, and so switch it on
/// for every child coming from an old version.
const String groupNamesBeforeRounding =
    'firstSteps,upTo10,upTo20,upTo100,upTo1000,withThousands,timesTables,'
    'reverseTimesTables,timesAndDivision,everyday';
