/// Which areas a new profile starts with. No Flutter dependency.
library;

import 'lesson.dart';

/// The answer to "which class?" when a profile is created.
///
/// Only a shortcut for filling in the visible groups and **never stored**: a
/// stored class would be stale after every summer, and a parent who adjusts
/// the areas later would have two settings contradicting each other.
enum SchoolLevel { preschool, grade1, grade2, grade3, grade4, everything }

/// The groups a child of this [level] is offered.
///
/// A rough guide, not a rule - a parent adjusts the groups. Checked against
/// the publisher's curriculum plans for the German textbook series "Denken und
/// Rechnen" (Westermann, 2024 edition, classes 1 to 3):
///
/// * class 1 goes up to 20 including crossing ten; money only up to 20 euros
///   and only full hours at the end - hence no money and no "time and time spans"
///   group, whose lessons go further,
/// * class 2 starts by repeating up to 20, then up to 100, all times tables,
///   dividing, money, clock times,
/// * class 3 starts by repeating tables and division (also with remainder),
///   then up to 1000, money with a decimal comma, time spans.
///
/// Rounding and estimating, written arithmetic and the groups for lengths and
/// weights belong to classes 3 and 4.
///
/// Written multiplication and division belong to class 4.
///
/// For class 4 no plan that is certainly from this series was found. The
/// ranges up to 1000 and 10000 are the closest the catalogue has, while that
/// school year goes up to a million.
///
/// From the second year on every level keeps the number range of the year
/// before: a school year starts with repetition, and a child who is offered
/// nothing but the new range has nowhere to go back to when it is too much.
Set<LessonGroup> visibleGroupsFor(SchoolLevel level) => switch (level) {
      SchoolLevel.preschool => const {LessonGroup.firstSteps},
      SchoolLevel.grade1 => const {
          LessonGroup.firstSteps,
          LessonGroup.upTo10,
          LessonGroup.upTo20,
        },
      // Keeps "up to 20" from year one: crossing ten is what regrouping up
      // to 100 is built on.
      SchoolLevel.grade2 => const {
          LessonGroup.upTo20,
          LessonGroup.upTo100,
          LessonGroup.timesTables,
          LessonGroup.reverseTimesTables,
          LessonGroup.everyday,
          LessonGroup.money,
        },
      // Keeps "up to 100" and the times tables from year two.
      SchoolLevel.grade3 => const {
          LessonGroup.upTo100,
          LessonGroup.upTo1000,
          LessonGroup.rounding,
          LessonGroup.written,
          LessonGroup.timesTables,
          LessonGroup.reverseTimesTables,
          LessonGroup.timesAndDivision,
          LessonGroup.everyday,
          LessonGroup.money,
          LessonGroup.measures,
        },
      // Keeps "up to 1000" from year three.
      SchoolLevel.grade4 => const {
          LessonGroup.upTo1000,
          LessonGroup.rounding,
          LessonGroup.written,
          LessonGroup.withThousands,
          LessonGroup.timesTables,
          LessonGroup.reverseTimesTables,
          LessonGroup.timesAndDivision,
          LessonGroup.writtenMulDiv,
          LessonGroup.everyday,
          LessonGroup.money,
          LessonGroup.measures,
        },
      SchoolLevel.everything => LessonGroup.values.toSet(),
    };
