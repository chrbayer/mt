import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../domain/assignment.dart';
import '../../domain/clock_speech.dart';
import '../../domain/lesson.dart';
import '../../domain/scoring.dart';
import '../../domain/task.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../common/star_row.dart';
import '../common/run_hints.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../lessons/pause_notice.dart';
import '../practice/practice_screen.dart';
import '../../l10n/l10n.dart';
import '../../l10n/lesson_texts.dart';
import '../../l10n/formatters.dart';
import '../../l10n/hint_texts.dart';

/// Below this height the screen tightens its spacing: a 10" tablet at density
/// 2 has 600 dp, and everything this screen can say has to fit at once.
const double _compactHeight = 700;

/// Shown after a completed run: what was achieved, and whether it was faster
/// than last time.
class ResultScreen extends ConsumerWidget {
  final LessonSpec lesson;
  final int? sessionId;
  final int taskCount;
  final int totalMs;
  final int wrongAttempts;

  /// The tasks that needed a second go, in the order they came up.
  final List<Task> wrongTasks;

  const ResultScreen({
    super.key,
    required this.lesson,
    required this.sessionId,
    required this.taskCount,
    required this.totalMs,
    required this.wrongAttempts,
    this.wrongTasks = const [],
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = MediaQuery.sizeOf(context).height < _compactHeight;
    // The same calculation only once.
    final seen = <String>{};
    final tricky = [
      for (final task in wrongTasks)
        if (seen.add(task.key)) task,
    ];
    // Whether this run was allowed to earn anything. Read from the stored
    // session rather than worked out again: the decision was made when the
    // run finished, against the cap as it stood then.
    final counted = sessionId == null ||
        (ref.watch(sessionScoredProvider(sessionId!)).value ?? true);

    // Shown as nothing when it counted for nothing. The same line a run
    // under ten tasks already follows: three golden stars beside "zählt
    // nicht" would be two answers to the same question.
    final stars =
        counted ? starsFor(wrongAttempts, taskCount, scored: lesson.scored) : 0;
    // One time, everywhere: what is shown here is what the leaderboard ranks
    // and what the learning curve plots. A second, penalty-free number would
    // only read as a contradiction.
    final scoredTotal = penalizedTimeMs(totalMs, wrongAttempts);
    final perTask = scoreMsPerTask(totalMs, wrongAttempts, taskCount);
    final penalty = scoredTotal - totalMs;
    // Two axes, deliberately: stars say how carefully this run went, bolts
    // how fast. A child who is careful but slow still gets three stars.
    final bolts =
        counted ? boltsFor(lesson.targetMsPerTask, perTask, taskCount) : 0;
    // No next bolt to chase either: this run cannot earn one however fast it
    // was, and naming a target would be an invitation to run it again.
    final nextBolt =
        counted ? nextBoltTargetMs(lesson.targetMsPerTask, bolts) : null;
    final user = ref.watch(activeUserProvider);
    final gate = ref.watch(practiceGateProvider);
    final streak = user == null
        ? 0
        : ref.watch(streaksProvider).value?[user.id] ?? 0;

    final capToday = user == null || counted
        ? null
        : ref
            .watch(scoredRunsTodayProvider(
              (userId: user.id, lessonId: lesson.id),
            ))
            .value;
    // Only when the cap is what stopped it - an abandoned run is not scored
    // either, and it does not reach this screen with something to explain.
    final usedUpToday = capToday?.used;

    // What the assignment behind this run asked for, if there is one. The
    // screen shows what was earned in letters the size of a hand; without
    // this it never showed what was wanted, so two stars left a child
    // guessing whether that finished the assignment or missed it by one.
    final assignment = user == null
        ? null
        : ref
            .watch(assignmentForLessonProvider(
              (userId: user.id, lessonId: lesson.id),
            ))
            .value;
    final assignmentStats = assignment == null
        ? null
        : ref.watch(assignmentStatsProvider(assignment)).value;
    final goal = assignmentStats == null
        ? null
        : (
            assignment: assignment!,
            // Judged by the domain rule, never re-derived here.
            qualified: qualifies(
              a: assignment,
              lesson: lesson,
              run: (
                finishedAtMs:
                    ref.watch(clockProvider)().millisecondsSinceEpoch,
                taskCount: taskCount,
                totalMs: totalMs,
                wrongAttempts: wrongAttempts,
              ),
              dueMs: assignmentStats.currentPeriod.dueMs,
            ),
            // This lesson's own share of the assignment: an assignment can
            // name several, and the child has just finished one of them.
            done: assignmentStats.progressOf(lesson.id)?.qualifyingRuns ?? 0,
            met: assignmentStats.progressOf(lesson.id)?.met ?? false,
          );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: compact
              ? const EdgeInsets.fromLTRB(28, 10, 40, 16)
              : const EdgeInsets.fromLTRB(28, 20, 40, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // This screen has no app bar, so it needs its own way back -
                  // otherwise the only exit is a button further down, and the
                  // system gesture nobody sees in immersive mode.
                  IconButton(
                    tooltip: context.l10n.commonBackToLessons,
                    iconSize: 34,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The name in the headline: praise reads better with
                        // it, and it makes plain which profile just earned
                        // this result.
                        Row(
                          children: [
                            if (user != null) ...[
                              Text(user.avatar,
                                  style: const TextStyle(fontSize: 44)),
                              const SizedBox(width: 14),
                            ],
                            Flexible(
                              child: Text(
                                user == null
                                    ? context.l10n.resultDone
                                    : context.l10n.resultDoneName(user.name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: compact
                                    ? Theme.of(context)
                                        .textTheme
                                        .headlineMedium
                                    : Theme.of(context)
                                        .textTheme
                                        .headlineLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lessonTitle(context.l10n, lesson),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                  // Up here rather than on a line of its own: the column has
                  // no room to spare, and the tasks that went wrong need it
                  // more than the streak does.
                  if (streak >= 2) ...[
                    const SizedBox(width: 16),
                    const Icon(Icons.local_fire_department_outlined,
                        size: 30, color: AppColors.profile1),
                    const SizedBox(width: 8),
                    // Not flexible: a second flex child would take half the
                    // row and leave the streak floating in its middle. As it
                    // is, the name gets all the rest and the streak sits at
                    // the edge; the cap only makes a long one wrap.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          context.l10n.resultStreak(streak),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: AppColors.profile1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: compact ? 6 : 20),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StarRow(earned: stars, size: compact ? 56 : 76),
                    if (lesson.targetMsPerTask > 0) ...[
                      const SizedBox(width: 28),
                      BoltRow(earned: bolts, size: compact ? 56 : 76),
                    ],
                  ],
                ),
              ),
              // The bolt that is still missing, and what it would take. A
              // target nobody can name is not a target.
              if (nextBolt != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
context.l10n.resultNextBolt(bolts + 1, formatPerTask(context.l10n, nextBolt)),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              // The extra line takes the space the gap below would have had:
              // this column has no room to grow, and the explanation is
              // worth more than the air. One line at most, so the two share
              // the slot - and "did not count today" outranks "too short",
              // because it is the one the child could not have foreseen.
              // The assignment comes first of the three: it is the only one
              // the child was working towards, and the other two cannot
              // apply while one is open anyway - the cap is suspended, and
              // an assignment never asks for fewer than ten tasks.
              if (goal != null) ...[
                SizedBox(height: compact ? 6 : 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: AssignmentGoalHint(
                    assignment: goal.assignment,
                    qualified: goal.qualified,
                    done: goal.done,
                    met: goal.met,
                    fontSize: 17,
                  ),
                ),
                SizedBox(height: compact ? 4 : 6),
              ] else if (usedUpToday != null) ...[
                SizedBox(height: compact ? 6 : 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: UsedUpTodayHint(
                    scoredToday: usedUpToday,
                    fontSize: 17,
                  ),
                ),
                SizedBox(height: compact ? 4 : 6),
              ] else if (taskCount < minTasksForAward && lesson.scored) ...[
                SizedBox(height: compact ? 6 : 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: ShortRunHint(
                    taskCount: taskCount,
                    scored: lesson.scored,
                    fontSize: 17,
                  ),
                ),
                SizedBox(height: compact ? 4 : 6),
              ] else
                SizedBox(height: compact ? 8 : 16),
              Row(
                children: [
                  _Metric(
                    label: context.l10n.resultMetricTasks,
                    value: '$taskCount',
                    compact: compact,
                  ),
                  // A lesson that is not scored shows no times at all - not
                  // even a quiet one. Counting apples is not a race.
                  if (lesson.scored)
                    _Metric(
                      label: context.l10n.resultMetricPerTask,
                      value: formatPerTask(context.l10n, perTask),
                      highlight: true,
                      compact: compact,
                    ),
                  _Metric(
                    label: context.l10n.resultMetricErrors,
                    value: '$wrongAttempts',
                    compact: compact,
                  ),
                ],
              ),
              // Where the extra seconds came from. Without this the time per
              // task would not match a stopwatch, and the rule would stay a
              // mystery until it cost a place in the ranking.
              if (wrongAttempts > 0 && lesson.scored)
                Padding(
                  padding: EdgeInsets.only(top: compact ? 6 : 14),
                  child: Text(
context.l10n.resultPenalty(formatDuration(context.l10n, penalty), wrongAttempts,
                        wrongAttemptPenaltyMs ~/ 1000),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: compact ? 17 : 19,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              if (tricky.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: compact ? 8 : 18),
                  child: _TrickyTasks(tasks: tricky),
                ),
              if (user != null && sessionId != null && lesson.scored)
                Expanded(
                  child: _ComparisonToLastRun(
                    userId: user.id,
                    lesson: lesson,
                    sessionId: sessionId!,
                    msPerTask: perTask,
                  ),
                )
              else
                const Spacer(),
              // The run just finished may well have been the one that used up
              // the time. "Nochmal" starts a new one, so it has to ask the
              // same question the start dialog asks.
              if (gate.pause != null)
                Padding(
                  padding: EdgeInsets.only(bottom: compact ? 8 : 12),
                  child: PauseNotice(allowance: gate.pause!, compact: true),
                ),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.refresh, size: 30),
                      label: Text(context.l10n.resultAgain),
                      onPressed: !gate.mayStart
                          ? null
                          : () => Navigator.of(context).pushReplacement(
                                MaterialPageRoute<void>(
                                  builder: (_) => PracticeScreen(
                                    lesson: lesson,
                                    taskCount: taskCount,
                                  ),
                                ),
                              ),
                    ),
                  ),
                  if (lesson.scored) const SizedBox(width: 16),
                  if (lesson.scored)
                    Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.leaderboard_outlined, size: 30),
                      label: Text(context.l10n.resultLeaderboard),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LeaderboardScreen(lesson: lesson),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.grid_view_rounded, size: 30),
                      label: Text(context.l10n.resultOtherLesson),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "4 Sekunden schneller als beim letzten Mal" - the single most motivating
/// number on this screen, so it gets its own block.
class _ComparisonToLastRun extends ConsumerWidget {
  final int userId;
  final LessonSpec lesson;
  final int sessionId;
  final double msPerTask;

  const _ComparisonToLastRun({
    required this.userId,
    required this.lesson,
    required this.sessionId,
    required this.msPerTask,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Session?>(
      future: ref.read(sessionRepositoryProvider).previousCompletedSession(
            userId: userId,
            lessonId: lesson.id,
            excludingSessionId: sessionId,
          ),
      builder: (context, snapshot) {
        final previous = snapshot.data;
        if (previous == null) {
          return _shrink(
            Text(
              context.l10n.resultFirstRun,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, color: AppColors.textMuted),
            ),
          );
        }

        final before = scoreMsPerTask(
          previous.totalMs,
          previous.wrongAttempts,
          previous.taskCount,
        );
        final delta = before - msPerTask;
        final faster = delta > 0;
        final text = delta.abs() < 100
            ? context.l10n.resultSameSpeed
            : faster
                ? context.l10n.resultFaster(formatPerTask(context.l10n, delta))
                : context.l10n.resultSlower(formatPerTask(context.l10n, -delta));

        return _shrink(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                faster ? Icons.trending_up : Icons.trending_flat,
                size: 44,
                color: faster ? AppColors.correct : AppColors.textMuted,
              ),
              const SizedBox(width: 16),
              Flexible(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: faster ? AppColors.correct : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Centres [child] and scales it down where the screen leaves it less height
/// than it needs.
Widget _shrink(Widget child) => LayoutBuilder(
      builder: (context, constraints) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth),
            child: child,
          ),
        ),
      ),
    );

/// The tasks that needed a second go, each with its solution. One row that
/// scrolls sideways, so that any number of them fits without the column
/// growing.
class _TrickyTasks extends StatelessWidget {
  final List<Task> tasks;

  const _TrickyTasks({required this.tasks});

  @override
  Widget build(BuildContext context) {
    final speech = ClockSpeech.forLanguage(
      Localizations.localeOf(context).languageCode,
    );
    return Row(
      children: [
        Text(
          context.l10n.resultTrickyHeading,
          style: const TextStyle(fontSize: 19, color: AppColors.textMuted),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final task in tasks)
                  Container(
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.divider, width: 1.5),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      taskWithSolution(context.l10n, task, speech),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final bool compact;

  const _Metric({
    required this.label,
    required this.value,
    required this.compact,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: EdgeInsets.symmetric(vertical: compact ? 6 : 18),
        decoration: BoxDecoration(
          color: highlight ? AppColors.correctSoft : AppColors.surface,
          border: Border.all(
            color: highlight ? AppColors.correct : AppColors.divider,
            width: highlight ? 3 : 1.5,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: compact ? 30 : 38,
                fontWeight: FontWeight.w700,
                color: highlight ? AppColors.correct : AppColors.text,
              ),
            ),
            SizedBox(height: compact ? 0 : 4),
            Text(
              label,
              style: const TextStyle(fontSize: 18, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
