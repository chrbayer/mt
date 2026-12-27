import 'package:material_ui/material_ui.dart';

import '../../domain/catalogue_area.dart';
import '../../domain/lesson.dart';
import '../../theme/app_theme.dart';
import '../common/star_row.dart';
import 'lesson_example.dart';
import '../../l10n/l10n.dart';
import '../../l10n/lesson_texts.dart';

/// One area on the start screen: its name, what it looks like, and how many
/// of its stars are there.
class AreaCard extends StatelessWidget {
  /// Fixed rather than a ratio: lower than a lesson tile, so that the areas
  /// stay an overview, and the same on every width.
  static const height = 168.0;

  final CatalogueArea area;

  /// Stars over **all** lessons of the area, whatever the filter leaves.
  final int earned;
  final int possible;
  final VoidCallback onTap;

  const AreaCard({
    super.key,
    required this.area,
    required this.earned,
    required this.possible,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.groupTint(area.first.index);
    final edge = AppColors.groupEdge(area.first.index);
    final done = earned >= possible;

    // One button, however many pieces it is drawn from.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: tint,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: edge, width: 1.5),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    groupTitle(context.l10n, area.first),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 21,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: LessonExample(
                            lesson: lessonById(areaExampleIds[area.first]!),
                            stacked: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      StarTotal(earned: earned, possible: possible, size: 17),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ExcludeSemantics(
                          child: LinearProgressIndicator(
                            value: possible == 0 ? 0 : earned / possible,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(4),
                            color: done ? AppColors.correct : AppColors.star,
                            backgroundColor: AppColors.surface,
                          ),
                        ),
                      ),
                      if (done) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.check_circle,
                            size: 24, color: AppColors.correct),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
