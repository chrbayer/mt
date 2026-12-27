import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../data/repositories/user_repository.dart';
import '../../domain/lesson_filter.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../../l10n/l10n.dart';
import '../../l10n/choice_texts.dart';

/// Sentinel value for the one non-[LessonFilter] entry in the popup menu, so
/// `onSelected` can tell the two kinds of item apart.
enum _MenuToggle { hideDoneAssignments }

/// The filter in the app bar of the start screen and of an area screen.
///
/// It belongs there rather than in the settings: it changes what is on the
/// screen, and a child should be able to put the lessons back without going
/// looking for a switch.
class CatalogueFilterMenu extends ConsumerWidget {
  final User user;

  /// On the start screen, where the assignment cards are: the icon also shows
  /// that finished ones are hidden.
  final bool onStartScreen;

  /// Offer "hide finished assignments" too - only where there is something to
  /// hide.
  final bool assignmentToggle;

  const CatalogueFilterMenu({
    super.key,
    required this.user,
    this.onStartScreen = false,
    this.assignmentToggle = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final idle = user.filter == LessonFilter.all &&
        !(onStartScreen && user.hideDoneAssignments);
    // Typed on `Object` rather than `LessonFilter`: the menu also carries the
    // assignment toggle, and `onSelected` tells the two apart by type.
    return PopupMenuButton<Object>(
      tooltip: context.l10n.lessonsFilterTooltip,
      icon: Icon(
        idle ? Icons.filter_list_off : Icons.filter_list,
        size: 28,
        color: idle ? AppColors.textMuted : AppColors.primary,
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
        if (assignmentToggle) ...[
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
    );
  }
}
