import 'package:material_ui/material_ui.dart';

import '../../data/repositories/stats_repository.dart';
import '../../domain/lesson.dart';
import '../../theme/app_theme.dart';
import '../common/star_row.dart';
import 'start_lesson_sheet.dart';
import '../../l10n/l10n.dart';
import '../../l10n/lesson_texts.dart';

/// "Zuletzt geübt": one row of small cards, the way back to what the child
/// was doing without going through an area. Nothing at all - no heading, no
/// gap - while there is nothing to show.
class RecentLessonsRow extends StatelessWidget {
  final List<LessonSpec> lessons;
  final Map<String, LessonStat> stats;

  /// Places in the row; fewer lessons leave the rest empty rather than
  /// stretching the cards.
  final int columns;

  const RecentLessonsRow({
    super.key,
    required this.lessons,
    required this.stats,
    required this.columns,
  });

  @override
  Widget build(BuildContext context) {
    if (lessons.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.lessonsRecentHeading,
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < columns; i++) ...[
                if (i > 0) const SizedBox(width: 16),
                Expanded(
                  child: i < lessons.length
                      ? _RecentCard(
                          key: Key('recent-${lessons[i].id}'),
                          lesson: lessons[i],
                          stars: stats[lessons[i].id]?.bestStars ?? 0,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  final LessonSpec lesson;
  final int stars;

  const _RecentCard({super.key, required this.lesson, required this.stars});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: Material(
        color: AppColors.groupTint(lesson.group.index),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: AppColors.groupEdge(lesson.group.index),
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => StartLessonSheet.show(context, lesson),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      lessonTitle(context.l10n, lesson),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    StarRow(earned: stars, size: 20),
                    const SizedBox(width: 10),
                    // Several number ranges have a lesson of the same name.
                    Expanded(
                      child: Text(
                        groupTitle(context.l10n, lesson.group),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 15,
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
      ),
    );
  }
}
