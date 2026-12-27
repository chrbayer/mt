import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/stats_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../domain/catalogue_area.dart';
import '../../domain/lesson.dart';
import '../../domain/practice_limit.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../common/star_row.dart';
import 'catalogue_filter_menu.dart';
import 'catalogue_progress.dart';
import 'lesson_tile.dart';
import 'nothing_left.dart';
import 'pause_notice.dart';
import '../../l10n/l10n.dart';
import '../../l10n/lesson_texts.dart';

/// The lessons of one area.
///
/// Only the group is passed in; the child, the filter and the results are
/// watched here, so that a finished run or a changed filter shows at once.
class AreaScreen extends ConsumerWidget {
  /// Any group of the area.
  final LessonGroup group;

  const AreaScreen({super.key, required this.group});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(activeUserProvider);
    if (user == null) return const Scaffold();

    // As on the start screen: the profile is a copy, and the one covered by
    // this screen is not listening while it is covered.
    ref.listen(usersProvider, (_, next) {
      final users = next.value;
      if (users != null) ref.read(activeUserProvider.notifier).refresh(users);
    });

    final stats = ref.watch(lessonStatsProvider(user.id)).value ?? const {};
    final allowance = ref.watch(practiceAllowanceProvider).value ??
        PracticeAllowance.unlimited;
    final area = catalogueAreas(user.visibleGroups)
        .where((a) => a.groups.contains(group))
        .firstOrNull;
    final lessons = area?.lessons ?? const <LessonSpec>[];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: Text(
                groupTitle(context.l10n, area?.first ?? group),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (area != null) ...[
              const SizedBox(width: 24),
              StarTotal(
                earned: earnedStars(lessons, stats),
                possible: possibleStars(lessons),
                size: 24,
              ),
            ],
          ],
        ),
        actions: [
          CatalogueFilterMenu(user: user),
          const SizedBox(width: 12),
        ],
      ),
      body: SingleChildScrollView(
        key: const Key('area'),
        padding: const EdgeInsets.fromLTRB(32, 8, 32, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!allowance.allowed)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: PauseNotice(allowance: allowance, compact: true),
              ),
            if (area == null)
              Padding(
                padding: const EdgeInsets.all(40),
                child: Text(
                  context.l10n.areaUnavailable,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 24, color: AppColors.textMuted),
                ),
              )
            else if (offeredLessons(user, lessons, stats).isEmpty)
              NothingLeft(text: context.l10n.areaNothingLeftText)
            else if (area.isPaired)
              _TablePairs(
                offered: offeredLessons(user, lessons, stats).toSet(),
                stats: stats,
              )
            else
              _Grid(
                lessons: offeredLessons(user, lessons, stats),
                stats: stats,
              ),
          ],
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  final List<LessonSpec> lessons;
  final Map<String, LessonStat> stats;

  const _Grid({required this.lessons, required this.stats});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => GridView.count(
          crossAxisCount: tileColumns(constraints.maxWidth),
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.4,
          children: [
            for (final lesson in lessons)
              LessonTile(lesson: lesson, stat: stats[lesson.id]),
          ],
        ),
      );
}

/// The times tables: each row forwards on the left and backwards on the
/// right, and two such pairs to a line where four tiles fit.
///
/// A lesson the filter has taken leaves its place empty, so that multiplying
/// stays left and dividing right; a row that is gone entirely closes up.
class _TablePairs extends StatelessWidget {
  /// Low enough that several rows are on screen at once, high enough for the
  /// example to stay legible.
  static const _tileHeight = 150.0;

  final Set<LessonSpec> offered;
  final Map<String, LessonStat> stats;

  const _TablePairs({required this.offered, required this.stats});

  @override
  Widget build(BuildContext context) {
    final pairs = [
      for (final pair in tablePairs())
        if (offered.contains(pair.times) || offered.contains(pair.divide)) pair,
    ];

    Widget place(LessonSpec lesson) => Expanded(
          child: SizedBox(
            height: _tileHeight,
            child: offered.contains(lesson)
                ? LessonTile(
                    key: Key('pair-${lesson.id}'),
                    lesson: lesson,
                    stat: stats[lesson.id],
                  )
                : null,
          ),
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final perLine = tileColumns(constraints.maxWidth) >= 4 ? 2 : 1;
        return Column(
          children: [
            for (var start = 0; start < pairs.length; start += perLine)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  children: [
                    for (var i = start; i < start + perLine; i++) ...[
                      // Wider between two pairs than inside one.
                      if (i > start) const SizedBox(width: 40),
                      if (i < pairs.length) ...[
                        place(pairs[i].times),
                        const SizedBox(width: 16),
                        place(pairs[i].divide),
                      ] else
                        const Spacer(flex: 2),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
