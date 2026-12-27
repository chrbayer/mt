import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/stats_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../domain/assignment.dart';
import '../../domain/lesson.dart';
import '../../domain/lesson_filter.dart';
import '../../domain/practice_limit.dart';
import '../../domain/scoring.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../common/star_row.dart';
import '../practice/practice_screen.dart';
import '../profiles/profile_badge.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';
import 'assignment_tile.dart';
import 'lesson_example.dart';
import 'pause_notice.dart';
import 'recommendation.dart';
import 'start_lesson_sheet.dart';
import '../../l10n/l10n.dart';
import '../../l10n/lesson_texts.dart';
import '../../l10n/formatters.dart';
import '../../l10n/choice_texts.dart';

/// Below this width the two labelled buttons in the app bar give up their
/// labels. "Statistik" and "Wechseln" cost about 180 dp of text between
/// them, and that is the whole difference: with the labels the bar overflows
/// below roughly 900 dp, without them it fits down to about 700.
///
/// A tablet never gets here - even a 1920x1200 ten-incher reports 960 dp.
/// This is the phone held sideways.
const double _compactBarWidth = 950;

/// Sentinel value for the one non-[LessonFilter] entry in the app bar's
/// popup menu, so `onSelected` can tell the two kinds of item apart.
enum _MenuToggle { hideDoneAssignments }

class LessonHomeScreen extends ConsumerStatefulWidget {
  const LessonHomeScreen({super.key});

  @override
  ConsumerState<LessonHomeScreen> createState() => _LessonHomeScreenState();
}

class _LessonHomeScreenState extends ConsumerState<LessonHomeScreen> {
  /// Where each group starts, for the jump bar.
  final _groupKeys = {
    for (final group in LessonGroup.values) group: GlobalKey(),
  };

  /// Scrolls until the group's heading is at the top, or as close to it as
  /// the end of the list allows.
  void _jumpTo(LessonGroup group) {
    final target = _groupKeys[group]!.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(activeUserProvider);
    if (user == null) return const Scaffold();

    // Keep the cached profile fresh after a rename.
    ref.listen(usersProvider, (_, next) {
      final users = next.value;
      if (users != null) ref.read(activeUserProvider.notifier).refresh(users);
    });

    final stats = ref.watch(lessonStatsProvider(user.id)).value ?? const {};
    final allowance = ref.watch(practiceAllowanceProvider).value ??
        PracticeAllowance.unlimited;
    final assignments =
        ref.watch(openAssignmentsProvider(user.id)).value ?? const [];
    // Lessons already carrying a card above: suggesting one of them a line
    // further down would be a contradiction, whether its card is still open
    // or already ticked off.
    final assignedLessonIds = {
      for (final a in assignments) ...a.lessonIds,
    };
    final compactBar = MediaQuery.sizeOf(context).width < _compactBarWidth;

    /// The lessons of a group after the child's filter has had its say.
    List<LessonSpec> offered(LessonGroup group) => [
          for (final lesson in lessonsInGroup(group))
            if (!hiddenByFilter(
              user.filter,
              lesson: lesson,
              stars: stats[lesson.id]?.bestStars ?? 0,
              bolts: stats[lesson.id]?.bestBolts ?? 0,
            ))
              lesson,
        ];

    final offeredGroups = [
      for (final group in user.visibleGroups)
        if (offered(group).isNotEmpty) group,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ProfileBadge(user: user, size: 28),
            const SizedBox(width: 24),
            // The running totals, right where the child looks anyway.
            //
            // Asymmetric on purpose: the stars carry the maximum, the bolts
            // only their count. That says which of the two is the goal -
            // care has a target to reach, speed is the extra on top. It also
            // happens to be what fits on a 10" tablet.
            StarTotal(
              earned: _earnedStars(user.visibleGroups, stats),
              possible: _possibleStars(user.visibleGroups),
              size: 24,
            ),
            const SizedBox(width: 18),
            StarTotal(
              earned: _earnedBolts(user.visibleGroups, stats),
              size: 24,
              bolts: true,
            ),
          ],
        ),
        actions: [
          // The filter belongs here rather than in the settings: it changes
          // what is on this screen, and a child should be able to put the
          // catalogue back without going looking for a switch.
          //
          // Typed on `Object` rather than `LessonFilter`: the menu now also
          // carries the assignment toggle below, and `onSelected` tells the
          // two apart by type.
          PopupMenuButton<Object>(
            tooltip: context.l10n.lessonsFilterTooltip,
            icon: Icon(
              user.filter == LessonFilter.all && !user.hideDoneAssignments
                  ? Icons.filter_list_off
                  : Icons.filter_list,
              size: 28,
              color:
                  user.filter == LessonFilter.all && !user.hideDoneAssignments
                      ? AppColors.textMuted
                      : AppColors.primary,
            ),
            onSelected: (value) {
              final repository = ref.read(userRepositoryProvider);
              if (value is LessonFilter) {
                repository.setLessonFilter(user.id, value);
              } else if (value == _MenuToggle.hideDoneAssignments) {
                repository.setHideDoneAssignments(
                  user.id,
                  !user.hideDoneAssignments,
                );
              }
            },
            itemBuilder: (context) => [
              for (final filter in LessonFilter.values)
                PopupMenuItem<Object>(
                  value: filter,
                  child: Row(
                    children: [
                      Icon(
                        filter == user.filter
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        size: 22,
                        color: filter == user.filter
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 12),
                      // Wraps rather than overflows: the longest label is a
                      // whole sentence, and the menu is only as wide as the
                      // button it hangs under.
                      Flexible(
                        child: Text(lessonFilterTitle(context.l10n, filter),
                            style: const TextStyle(fontSize: 19)),
                      ),
                    ],
                  ),
                ),
              // Only where there is something to hide: with no assignment at
              // all, this switch would have nothing to do.
              if (assignments.isNotEmpty) ...[
                const PopupMenuDivider(),
                PopupMenuItem<Object>(
                  value: _MenuToggle.hideDoneAssignments,
                  child: Row(
                    children: [
                      Icon(
                        user.hideDoneAssignments
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        size: 22,
                        color: user.hideDoneAssignments
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(context.l10n.lessonsHideDoneAssignments,
                            style: const TextStyle(fontSize: 19)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(width: 4),
          // The label is what gives way when the bar runs short, not the
          // button: a child has to be able to reach both of these.
          if (compactBar)
            IconButton(
              tooltip: context.l10n.lessonsStatsLabel,
              icon: const Icon(Icons.insights_outlined, size: 28),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StatsScreen()),
              ),
            )
          else
            TextButton.icon(
              icon: const Icon(Icons.insights_outlined, size: 28),
              label: Text(context.l10n.lessonsStatsLabel,
                  style: const TextStyle(fontSize: 20)),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StatsScreen()),
              ),
            ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: context.l10n.lessonsSettingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(width: 4),
          if (compactBar)
            IconButton(
              tooltip: context.l10n.lessonsSwitchLabel,
              icon: const Icon(Icons.logout, size: 26),
              onPressed: () {
                ref.read(activeUserProvider.notifier).logout();
                Navigator.of(context).pop();
              },
            )
          else
            TextButton.icon(
              icon: const Icon(Icons.logout, size: 26),
              label: Text(context.l10n.lessonsSwitchLabel,
                  style: const TextStyle(fontSize: 20)),
              onPressed: () {
                ref.read(activeUserProvider.notifier).logout();
                Navigator.of(context).pop();
              },
            ),
          const SizedBox(width: 12),
        ],
      ),
      body: user.visibleGroups.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Text(
                  context.l10n.lessonsNoGroup,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 24, color: AppColors.textMuted),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // With two groups there is nothing to jump over.
                if (offeredGroups.length >= 3)
                  _JumpBar(groups: offeredGroups, onJump: _jumpTo),
                Expanded(
                  // Not a ListView: that one builds only what is near the
                  // screen, so a group further down has no context yet and
                  // there would be nothing to scroll to. Built whole, the
                  // first tap lands on the right heading, the last group
                  // included - and a catalogue of this size is cheap.
                  child: SingleChildScrollView(
                    key: const Key('catalogue'),
                    padding: const EdgeInsets.fromLTRB(32, 8, 32, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Above the recommendation and above the break notice: an
                        // assignment answers "what now?" better than either, and a
                        // finished card is the reward for finishing it.
                        //
                        // No `if (assignments.isNotEmpty)` guard here any more: once
                        // a single assignment's day is over unless carried over, the
                        // group itself can end up with nothing to show even though
                        // the list is not empty, and it already decides that case on
                        // its own (see below) - including its own bottom padding, so
                        // there is nothing left to wrap here.
                        _AssignmentGroup(
                          assignments: assignments,
                          hideDone: user.hideDoneAssignments,
                        ),
                        if (!allowance.allowed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: PauseNotice(allowance: allowance, compact: true),
                          ),
                        _RecommendationCard(
                          // A lesson the child has filtered away, or that already
                          // has a card above, must not be suggested a line later.
                          recommendation: recommendLesson(
                            candidates: [
                              for (final group in user.visibleGroups)
                                for (final lesson in offered(group))
                                  if (!assignedLessonIds.contains(lesson.id)) lesson,
                            ],
                            stats: stats,
                          ),
                          userId: user.id,
                        ),
                        for (final group in offeredGroups)
                            Padding(
                              key: _groupKeys[group],
                              padding: const EdgeInsets.only(bottom: 28),
                              child: _LessonGroup(
                                title: groupTitle(context.l10n, group),
                                lessons: offered(group),
                                stats: stats,
                              ),
                            ),
                        if (offeredGroups.isEmpty) const _NothingLeft(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// One chip per group on offer, fixed above the catalogue.
class _JumpBar extends StatelessWidget {
  final List<LessonGroup> groups;
  final void Function(LessonGroup) onJump;

  const _JumpBar({required this.groups, required this.onJump});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(32, 4, 32, 4),
      child: Row(
        children: [
          for (final group in groups)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Material(
                key: Key('jump-${group.name}'),
                color: AppColors.groupTint(group.index),
                shape: StadiumBorder(
                  side: BorderSide(
                    color: AppColors.groupEdge(group.index),
                    width: 1.5,
                  ),
                ),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => onJump(group),
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        groupTitle(context.l10n, group),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// What is left when the filter has taken everything away.
///
/// Not an empty screen: a child who has just finished the last lesson should
/// read that they finished it, and find the way back in the same breath.
class _NothingLeft extends StatelessWidget {
  const _NothingLeft();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.correctSoft,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.correct, width: 2),
        ),
        child: Column(
          children: [
            const Icon(Icons.emoji_events_outlined,
                size: 64, color: AppColors.correct),
            const SizedBox(height: 12),
            Text(
              context.l10n.lessonsNothingLeftTitle,
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(color: AppColors.correct),
            ),
            const SizedBox(height: 6),
            Text(
              context.l10n.lessonsNothingLeftText,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, color: AppColors.text),
            ),
          ],
        ),
      );
}

/// Bolts a child has collected, counted like the stars: over every lesson of
/// every group they can see, best run once.
int _earnedBolts(List<LessonGroup> groups, Map<String, LessonStat> stats) {
  var total = 0;
  for (final group in groups) {
    for (final lesson in lessonsInGroup(group)) {
      total += stats[lesson.id]?.bestBolts ?? 0;
    }
  }
  return total;
}

/// Stars a child has collected in the groups they can see - each lesson's
/// best run counted once.
///
/// Deliberately over `lessonsInGroup` rather than over what the filter leaves
/// standing: hiding a finished lesson is a way of tidying the list, not of
/// giving its stars back. Only a parent unlocking or locking a group changes
/// what there is to collect.
int _earnedStars(List<LessonGroup> groups, Map<String, LessonStat> stats) {
  var total = 0;
  for (final group in groups) {
    for (final lesson in lessonsInGroup(group)) {
      total += stats[lesson.id]?.bestStars ?? 0;
    }
  }
  return total;
}

int _possibleStars(List<LessonGroup> groups) {
  var lessons = 0;
  for (final group in groups) {
    lessons += lessonsInGroup(group).length;
  }
  return lessons * maxStars;
}

/// One suggestion above the catalogue: with that many lessons on offer, "what
/// now?" is a real question, and the app knows the answer better than a
/// seven-year-old scrolling.
class _RecommendationCard extends ConsumerWidget {
  final Recommendation? recommendation;
  final int userId;

  const _RecommendationCard({
    required this.recommendation,
    required this.userId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestion = recommendation;
    if (suggestion == null) return const SizedBox.shrink();

    // The same three levels the start sheet resolves. Deliberately nullable:
    // starting the run with an invented ten while the stored length is still
    // being read would hand out the wrong length.
    final taskCount = ref
        .watch(resolvedTaskCountProvider(
            (userId: userId, lessonId: suggestion.lesson.id)))
        .value;
    // The card is a third door into a run, so it asks the same question the
    // other two ask.
    final gate = ref.watch(practiceGateProvider);
    final ready = gate.mayStart && taskCount != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Material(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: !ready
              ? null
              : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PracticeScreen(
                        lesson: suggestion.lesson,
                        taskCount: taskCount,
                      ),
                    ),
                  ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primary, width: 2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb_outline,
                    size: 34, color: AppColors.primary),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        suggestion.headline(context.l10n),
                        style: const TextStyle(
                          fontSize: 17,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Text(
                        context.l10n.lessonsRecommendTitle(
                          lessonTitle(context.l10n, suggestion.lesson),
                          groupTitle(context.l10n, suggestion.lesson.group),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                LessonExample(
                  lesson: suggestion.lesson,
                  fontSize: 24,
                  stacked: false,
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow_rounded, size: 30),
                  label: Text(context.l10n.lessonsRecommendGo),
                  onPressed: !ready
                      ? null
                      : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PracticeScreen(
                                lesson: suggestion.lesson,
                                taskCount: taskCount,
                              ),
                            ),
                          ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Deine Aufgaben": the same grid the catalogue groups use, sorted by
/// deadline - the soonest first, and a met one sunk to the end regardless of
/// its own deadline, since "what's next?" is not what a finished card
/// answers any more.
class _AssignmentGroup extends ConsumerWidget {
  final List<Assignment> assignments;

  /// Whether a met card should be left out of the grid rather than shown
  /// ticked off - the profile setting `users.hide_done_assignments`.
  final bool hideDone;

  const _AssignmentGroup({required this.assignments, required this.hideDone});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();

    // One card per lesson, not per assignment: an assignment can name
    // several, and for the child each of them is its own card - exactly as
    // it looked when an assignment could only hold one.
    //
    // Watched here, once, so the sort and the tile below draw on the same
    // numbers; asking twice would risk the two disagreeing for a frame.
    final entries = [
      for (final a in assignments)
        // A single assignment whose day is over is gone, unless it is
        // carried over and still unfinished.
        if (stillShown(a, now,
            met: ref.watch(assignmentStatsProvider(a)).value?.settled ??
                false))
          for (final lesson in [
            for (final id in a.lessonIds) ?lessonByIdOrNull(id),
          ])
            (
              assignment: a,
              lesson: lesson,
              met: ref
                      .watch(assignmentStatsProvider(a))
                      .value
                      ?.progressOf(lesson.id)
                      ?.met ??
                  false,
              dueMs: periodAt(a, now).dueMs,
            ),
    ]..sort((x, y) {
        if (x.met != y.met) return x.met ? 1 : -1;
        if (x.dueMs != y.dueMs) return x.dueMs.compareTo(y.dueMs);
        // Two daily assignments are due at the same instant, so the deadline
        // cannot separate them. The one that has been standing longer goes
        // first, and within one assignment the catalogue's own order -
        // anything else would let the cards shuffle about.
        final byAge =
            x.assignment.createdAtMs.compareTo(y.assignment.createdAtMs);
        if (byAge != 0) return byAge;
        return x.lesson.group.index.compareTo(y.lesson.group.index);
      });

    // Nothing to show at all: every assignment's period is over and none of
    // them is carried over. No heading either - an empty section under
    // "Deine Aufgaben" would read as a bug in the catalogue below it, not as
    // "nothing due". The bottom padding lives here rather than around this
    // widget so that it disappears along with everything else.
    if (entries.isEmpty) return const SizedBox.shrink();

    final visible = [
      for (final entry in entries)
        if (!(hideDone && entry.met)) entry,
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.lessonsAssignmentsHeading,
              style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            // Everything was met and the child chose to hide it. Not a blank
            // stretch under the heading either: the point of the setting is
            // to tidy up, not to make the work invisible.
            Row(
              children: [
                const Icon(Icons.check_circle,
                    color: AppColors.correct, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.l10n.lessonsAssignmentsAllDone,
                    style: const TextStyle(
                        fontSize: 22, color: AppColors.textMuted),
                  ),
                ),
              ],
            )
          else
            LayoutBuilder(
              builder: (context, constraints) => GridView.count(
                crossAxisCount: tileColumns(constraints.maxWidth),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.4,
                children: [
                  for (final entry in visible)
                    AssignmentTile(
                      assignment: entry.assignment,
                      lesson: entry.lesson,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// How many tiles fit side by side before the footer starts losing text.
///
/// A practised tile's footer carries six symbols - three stars and three
/// bolts at 24 dp each - and the time has to fit beside them. Of everything
/// in that row only the time sits in an `Expanded`, so it is the only part
/// that gives way, and below roughly 260 dp of tile width it gives way to
/// nothing: measured at 960 dp with four columns, "125,0 s" was left with
/// 19 dp and "noch nicht geübt" with 95.
///
/// Four columns used to be hard-coded. No test saw it, because the layout
/// tests render at devicePixelRatio 1 on a 1280 dp screen - the generous
/// case. A 10" tablet with 1920x1200 pixels reports 960 dp, and that is an
/// ordinary tablet, not a corner.
///
/// The thresholds come out of that 260 dp: with the list's 32 dp of padding
/// on each side and 16 dp between tiles, n columns need
/// `276 * n + 48` of width.
int tileColumns(double width) {
  if (width >= 1160) return 4;
  if (width >= 880) return 3;
  return 2;
}

class _LessonGroup extends StatelessWidget {
  final String title;
  final List<LessonSpec> lessons;
  final Map<String, LessonStat> stats;

  const _LessonGroup({
    required this.title,
    required this.lessons,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) => GridView.count(
            crossAxisCount: tileColumns(constraints.maxWidth),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.4,
            children: [
              for (final lesson in lessons)
                _LessonTile(lesson: lesson, stat: stats[lesson.id]),
            ],
          ),
        ),
      ],
    );
  }
}

class _LessonTile extends StatelessWidget {
  final LessonSpec lesson;
  final LessonStat? stat;

  const _LessonTile({required this.lesson, required this.stat});

  @override
  Widget build(BuildContext context) {
    // Each group in its own pastel, so the catalogue falls into blocks and
    // the seam between two groups is visible before a heading is read.
    return Material(
      color: AppColors.groupTint(lesson.group.index),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => StartLessonSheet.show(context, lesson),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: AppColors.groupEdge(lesson.group.index),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lessonTitle(context.l10n, lesson),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              // The example scales down on a 10" tablet rather than clipping;
              // three-digit tasks are noticeably wider than two-digit ones.
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: LessonExample(lesson: lesson),
                  ),
                ),
              ),
              Row(
                children: [
                  // Three stars on every tile - the empty ones show at a
                  // glance what is still untouched.
                  StarRow(
                    earned: stat?.bestStars ?? 0,
                    faded: stat == null,
                    size: 24,
                  ),
                  // Bolts only where time is measured, and only once there
                  // is a time: on an untouched lesson three grey bolts say
                  // nothing the three grey stars have not already said, and
                  // six icons crowd out "noch nicht geübt".
                  if (stat != null && lesson.targetMsPerTask > 0) ...[
                    const SizedBox(width: 4),
                    BoltRow(earned: stat!.bestBolts, size: 24),
                  ],
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      stat == null
                          ? context.l10n.lessonsNotPractised
                          : lesson.scored
                              ? formatPerTask(context.l10n, stat!.bestScoreMs)
                              : context.l10n.lessonsPractisedTimes(stat!.runs),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        color: AppColors.textMuted,
                      ),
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
