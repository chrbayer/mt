import 'package:material_ui/material_ui.dart';

import '../../data/repositories/stats_repository.dart';
import '../../domain/lesson.dart';
import '../../theme/app_theme.dart';
import '../common/star_row.dart';
import 'lesson_example.dart';
import 'start_lesson_sheet.dart';
import '../../l10n/l10n.dart';
import '../../l10n/lesson_texts.dart';
import '../../l10n/formatters.dart';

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

/// One lesson of the catalogue, with what has been earned in it.
class LessonTile extends StatelessWidget {
  final LessonSpec lesson;
  final LessonStat? stat;

  const LessonTile({super.key, required this.lesson, required this.stat});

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
