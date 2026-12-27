import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../domain/assignment.dart';
import '../../domain/lesson.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import 'assignment_editor.dart';
import '../../l10n/l10n.dart';
import '../../l10n/lesson_texts.dart';
import '../../l10n/formatters.dart';

/// What a parent set up for each child: which lesson, on what rhythm, to
/// what minimum - and, underneath, how often the goal was actually held.
///
/// Filtered by child the same way the run log is, because the question here
/// is the same one: "what has this child been asked to do, and how is it
/// going".
///
/// An open assignment can be changed, and changing it re-judges what is
/// behind it: nothing about an assignment is frozen, it is all worked out
/// from the runs each time it is read. Raising the bar can therefore take
/// today's tick away again, which is exactly what raising a bar means.
/// Child and lesson stay put - see [AssignmentEditor].
class AssignmentsTab extends ConsumerStatefulWidget {
  const AssignmentsTab({super.key});

  @override
  ConsumerState<AssignmentsTab> createState() => _AssignmentsTabState();
}

class _AssignmentsTabState extends ConsumerState<AssignmentsTab> {
  int? _filter;

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(usersProvider).value ?? const <User>[];
    final all = ref.watch(assignmentsProvider(_filter)).value ??
        const <Assignment>[];
    final now = ref.watch(clockProvider)();
    final hideFinished =
        ref.watch(preferencesProvider).value?.hideFinishedAssignments ??
            false;

    // Watched once per assignment, here, so the filter and every row below
    // judge "finished" against the same numbers.
    final finished = {
      for (final a in all)
        a.id: isFinished(a, now,
            met: ref.watch(assignmentStatsProvider(a)).value?.settled ??
                false),
    };
    final assignments = [
      for (final a in all)
        if (!hideFinished || !finished[a.id]!) a,
    ];
    final hiddenCount = all.length - assignments.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 16, 32, 8),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(context.l10n.assignmentsAll,
                          style: const TextStyle(fontSize: 19)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      selected: _filter == null,
                      onSelected: (_) => setState(() => _filter = null),
                    ),
                    for (final user in users)
                      ChoiceChip(
                        label: Text(
                          '${user.avatar}  ${user.name}',
                          style: const TextStyle(fontSize: 19),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        selected: _filter == user.id,
                        onSelected: (_) => setState(() => _filter = user.id),
                      ),
                  ],
                ),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.add_task, size: 26),
                label: Text(context.l10n.assignmentsNew),
                onPressed: () => AssignmentEditor.show(context),
              ),
            ],
          ),
        ),
        // Its own row, not squeezed in with the child chips above: the two
        // filters are independent of each other, and a shared row would
        // hide that.
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 8),
          child: Row(
            children: [
              FilterChip(
                label: Text(context.l10n.assignmentsHideFinished,
                    style: const TextStyle(fontSize: 19)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                selected: hideFinished,
                onSelected: (on) => ref
                    .read(settingsRepositoryProvider)
                    .setHideFinishedAssignments(on),
              ),
              // Only where it actually hides something: a chip that could
              // silently show fewer rows would read as a complete list when
              // it is not.
              if (hideFinished && hiddenCount > 0) ...[
                const SizedBox(width: 12),
                Text(
context.l10n.assignmentsHiddenCount(hiddenCount),
                  style: const TextStyle(
                      fontSize: 16, color: AppColors.textMuted),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: all.isEmpty
              ? Center(
                  child: Text(
                    context.l10n.assignmentsEmpty,
                    style: const TextStyle(
                        fontSize: 22, color: AppColors.textMuted),
                  ),
                )
              : assignments.isEmpty
                  ? Center(
                      child: Text(
                        context.l10n.assignmentsNoneOpen,
                        style: const TextStyle(
                            fontSize: 22, color: AppColors.textMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(32, 8, 32, 32),
                      itemCount: assignments.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _AssignmentRow(
                        assignment: assignments[index],
                        user: users
                            .where((u) => u.id == assignments[index].userId)
                            .firstOrNull,
                      ),
                    ),
        ),
      ],
    );
  }
}

class _AssignmentRow extends ConsumerWidget {
  final Assignment assignment;
  final User? user;

  const _AssignmentRow({required this.assignment, required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(assignmentStatsProvider(assignment)).value;
    final lessons = [
      for (final id in assignment.lessonIds) ?lessonByIdOrNull(id),
    ];
    final now = ref.watch(clockProvider)();
    final ended = !assignment.isOpen;
    // The counterpart of `stillShown`: ended by hand, or a single one whose
    // day is over and was never carried over unmet. "Ändern" and "Beenden"
    // stop making sense for either - there is nothing left to change or to
    // end - so this, not `ended` alone, decides which buttons the row gets.
    final finished =
        isFinished(assignment, now, met: stats?.settled ?? false);
    // The rhythm shows up twice in this row, once as its own word and once
    // as the unit the statistic counts in.
    final daily = assignment.rhythm == AssignmentRhythm.daily;
    final l10n = context.l10n;
    // Picks the unit - days or weeks - in the statistic's sentence.
    final periodWord = daily ? 'daily' : 'weekly';
    // A repeating one says how often; a single one says when, because that
    // is what makes a row of them read as a plan.
    final rhythmWord = assignment.repeats
        ? (daily ? l10n.assignmentsDaily : l10n.assignmentsWeekly)
        : '${formatDeadline(l10n, assignment, now: now)}'
            '${assignment.carryOver ? ' · ${l10n.assignmentsCarriesOver}' : ''}';

    return Opacity(
      opacity: finished ? 0.6 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.divider, width: 1.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (user != null) ...[
                  Text(user!.avatar, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 8),
                  Text(
                    user!.name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.profileColor(user!.colorIndex),
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Text(
                    lessons.isEmpty
                        ? assignment.lessonIds.join(', ')
                        : lessons.length == 1
                            ? '${lessonTitle(context.l10n, lessons.single)} · '
                                '${groupTitle(context.l10n, lessons.single.group)}'
                            : l10n.assignmentsLessonCount(lessons.length),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w600),
                  ),
                ),
                if (!finished) ...[
                  TextButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 22),
                    label: Text(l10n.assignmentsEdit),
                    onPressed: () =>
                        AssignmentEditor.show(context, existing: assignment),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.stop_circle_outlined, size: 22),
                    label: Text(l10n.assignmentsEnd),
                    onPressed: () => ref
                        .read(assignmentRepositoryProvider)
                        .endAssignment(
                          assignment.id,
                          DateTime.now().millisecondsSinceEpoch,
                        ),
                  ),
                ] else
                  // A finished single assignment cannot sensibly be changed
                  // or ended any more, and four buttons do not reliably fit
                  // this row on a 960 dp tablet anyway - this one replaces
                  // both instead of joining them.
                  TextButton.icon(
                    icon: const Icon(Icons.replay, size: 22),
                    label: Text(l10n.assignmentsRepeat),
                    onPressed: () =>
                        AssignmentEditor.show(context, template: assignment),
                  ),
                IconButton(
                  tooltip: l10n.assignmentsDelete,
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.textMuted),
                  onPressed: () => ref
                      .read(assignmentRepositoryProvider)
                      .deleteAssignment(assignment.id),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [
                rhythmWord,
                l10n.assignmentsRunsOfTasks(
                    assignment.runs, assignment.taskCount),
                if (assignment.minStars > 0)
                  l10n.assignmentsMinStars(assignment.minStars),
                if (assignment.minBolts > 0)
                  l10n.assignmentsMinBolts(assignment.minBolts),
              ].join(' · '),
              style: const TextStyle(fontSize: 16, color: AppColors.textMuted),
            ),
            if (stats != null) ...[
              const SizedBox(height: 8),
              // One line per lesson, each with its own count: every lesson
              // of an assignment is measured on its own, and the assignment
              // is done when all of them are.
              if (!ended)
                for (final lesson in lessons)
                  _LessonLine(
                    lesson: lesson,
                    progress: stats.progressOf(lesson.id),
                    runs: assignment.runs,
                    showTitle: lessons.length > 1,
                    // A tally over periods is a statement about repetition.
                    // A single assignment has one period, and "davor 0 von 1
                    // Tagen" would be counting a thing that happened once.
                    closedMet: assignment.repeats
                        ? stats.closedMetByLesson[lesson.id] ?? 0
                        : 0,
                    closedTotal:
                        assignment.repeats ? stats.closed.length : 0,
                    periodWord: periodWord,
                  ),
              const SizedBox(height: 4),
              if (assignment.repeats)
                Row(
                  children: [
                    Text(
                      stats.closed.isEmpty
                          ? l10n.assignmentsNoClosedPeriod
                          : l10n.assignmentsMetOf(stats.closedMet,
                              stats.closed.length, periodWord),
                      style: const TextStyle(
                          fontSize: 15, color: AppColors.textMuted),
                    ),
                    const SizedBox(width: 10),
                    // The last fourteen closed periods as a strip of dots -
                    // "how often" at a glance, without a table to read.
                    for (final met in _lastFourteen(stats.closed))
                      Padding(
                        padding: const EdgeInsets.only(right: 3),
                        child: Icon(
                          Icons.circle,
                          size: 10,
                          color: met ? AppColors.correct : AppColors.divider,
                        ),
                      ),
                  ],
                )
              else
                // One period, so one verdict - and it says whether anything
                // was made up afterwards, because that is the only thing a
                // carried-over assignment adds.
                Text(
                  _singleVerdict(l10n, assignment, stats),
                  style: TextStyle(
                    fontSize: 15,
                    color: stats.closed.isEmpty || stats.closed.single
                        ? AppColors.textMuted
                        : AppColors.profile1,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  List<bool> _lastFourteen(List<bool> closed) =>
      closed.length <= 14 ? closed : closed.sublist(closed.length - 14);
}

/// Where one lesson of an assignment stands in the period running now.
class _LessonLine extends StatelessWidget {
  final LessonSpec lesson;
  final AssignmentProgress? progress;
  final int runs;

  /// With a single lesson the heading above already names it, so repeating
  /// it here would only take the room the numbers need.
  final bool showTitle;

  /// How many of the closed periods this lesson met, and how many there
  /// were. The dot strip below says a period was missed; this says by which
  /// lesson, which is the only half a parent can act on.
  final int closedMet;
  final int closedTotal;
  final String periodWord;

  const _LessonLine({
    required this.lesson,
    required this.progress,
    required this.runs,
    required this.showTitle,
    required this.closedMet,
    required this.closedTotal,
    required this.periodWord,
  });

  @override
  Widget build(BuildContext context) {
    final done = progress?.met ?? false;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: done ? AppColors.correct : AppColors.divider,
          ),
          const SizedBox(width: 8),
          if (showTitle) ...[
            Flexible(
              child: Text(
                lessonTitle(context.l10n, lesson),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            '${progress?.qualifyingRuns ?? 0}/$runs',
            style: const TextStyle(fontSize: 16, color: AppColors.textMuted),
          ),
          if (closedTotal > 0) ...[
            const SizedBox(width: 10),
            Text(
              '· ${context.l10n.assignmentsBefore(closedMet, closedTotal, periodWord)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                // The one that keeps falling short is the one to talk about,
                // so it does not read like the others.
                color: closedMet < closedTotal
                    ? AppColors.profile1
                    : AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// How a single assignment ended up, in one line.
///
/// The dot strip and "an X von Y Tagen" belong to a repeating one. Here
/// there is exactly one period, so there is exactly one thing to say.
String _singleVerdict(
    AppLocalizations l10n, Assignment a, AssignmentStats stats) {
  if (stats.closed.isEmpty) {
    return stats.met ? l10n.assignmentsVerdictMet : l10n.assignmentsVerdictPending;
  }
  if (stats.closed.single) return l10n.assignmentsVerdictMet;
  return stats.settled
      ? l10n.assignmentsVerdictLate
      : l10n.assignmentsVerdictMissed;
}
