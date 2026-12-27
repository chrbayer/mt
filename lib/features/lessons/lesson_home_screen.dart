import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/user_repository.dart';
import '../../domain/assignment.dart';
import '../../domain/catalogue_area.dart';
import '../../domain/lesson.dart';
import '../../domain/practice_limit.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../common/star_row.dart';
import '../practice/practice_screen.dart';
import '../profiles/profile_badge.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';
import 'area_card.dart';
import 'area_screen.dart';
import 'assignment_tile.dart';
import 'catalogue_filter_menu.dart';
import 'catalogue_progress.dart';
import 'lesson_example.dart';
import 'lesson_tile.dart';
import 'nothing_left.dart';
import 'pause_notice.dart';
import 'recent_lessons_row.dart';
import 'recommendation.dart';
import '../../l10n/l10n.dart';
import '../../l10n/lesson_texts.dart';

/// Below this width the two labelled buttons in the app bar give up their
/// labels. "Statistik" and "Wechseln" cost about 180 dp of text between
/// them, and that is the whole difference: with the labels the bar overflows
/// below roughly 900 dp, without them it fits down to about 700.
///
/// A tablet never gets here - even a 1920x1200 ten-incher reports 960 dp.
/// This is the phone held sideways.
const double _compactBarWidth = 950;

class LessonHomeScreen extends ConsumerWidget {
  const LessonHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

    /// The lessons of a set after the child's filter has had its say.
    List<LessonSpec> offered(List<LessonSpec> lessons) =>
        offeredLessons(user, lessons, stats);

    final offeredAll = offered([
      for (final group in user.visibleGroups) ...lessonsInGroup(group),
    ]);
    final areas = [
      for (final area in catalogueAreas(user.visibleGroups))
        if (offered(area.lessons).isNotEmpty) area,
    ];
    final allLessons = [
      for (final group in user.visibleGroups) ...lessonsInGroup(group),
    ];

    // A lesson the child has filtered away, or that already has a card above,
    // must not be suggested a line later.
    final recommendation = recommendLesson(
      candidates: [
        for (final lesson in offeredAll)
          if (!assignedLessonIds.contains(lesson.id)) lesson,
      ],
      stats: stats,
    );

    // For "Zuletzt geübt" only the cards that are actually above count: a
    // single assignment whose day is over stays open in the database, and
    // would otherwise keep its lesson out of the row for good. A card hidden
    // as done still counts, as for the recommendation.
    final now = ref.watch(clockProvider)();
    final onCards = {
      for (final a in assignments)
        if (stillShown(a, now,
            met:
                ref.watch(assignmentStatsProvider(a)).value?.settled ?? false))
          ...a.lessonIds,
    };

    return Scaffold(
      appBar: AppBar(
        // Shrinks as a whole rather than overflow: a long name and totals in
        // the hundreds leave no room to spare on a 960 dp tablet.
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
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
                earned: earnedStars(allLessons, stats),
                possible: possibleStars(allLessons),
                size: 24,
              ),
              const SizedBox(width: 18),
              StarTotal(
                earned: earnedBolts(allLessons, stats),
                size: 24,
                bolts: true,
              ),
            ],
          ),
        ),
        actions: [
          CatalogueFilterMenu(
            user: user,
            onStartScreen: true,
            // Only where there is something to hide: with no assignment at
            // all, that switch would have nothing to do.
            assignmentToggle: assignments.isNotEmpty,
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
          : SingleChildScrollView(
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
                    recommendation: recommendation,
                    userId: user.id,
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) => RecentLessonsRow(
                      columns: tileColumns(constraints.maxWidth),
                      stats: stats,
                      lessons: recentLessons(
                        candidates: offeredAll,
                        lastPlayed: {
                          for (final entry in stats.entries)
                            entry.key: entry.value.lastPlayed,
                        },
                        excluded: {
                          ...onCards,
                          ?recommendation?.lesson.id,
                        },
                        limit: tileColumns(constraints.maxWidth),
                      ),
                    ),
                  ),
                  if (areas.isEmpty)
                    NothingLeft(text: context.l10n.lessonsNothingLeftText)
                  else ...[
                    Text(context.l10n.lessonsAreasHeading,
                        style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) => GridView(
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: tileColumns(constraints.maxWidth),
                          mainAxisExtent: AreaCard.height,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                        ),
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (final area in areas)
                            AreaCard(
                              key: Key('area-${area.first.name}'),
                              area: area,
                              earned: earnedStars(area.lessons, stats),
                              possible: possibleStars(area.lessons),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      AreaScreen(group: area.first),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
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

/// "Deine Aufgaben": the same grid the lesson tiles of an area use, sorted by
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
