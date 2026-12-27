import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../l10n/l10n.dart';

/// What is left when the filter has taken everything away.
///
/// Not an empty screen: a child who has just finished the last lesson should
/// read that they finished it, and find the way back in the same breath.
class NothingLeft extends StatelessWidget {
  /// What the filter took and how to get it back - the whole catalogue on the
  /// start screen, the area's lessons inside one.
  final String text;

  const NothingLeft({super.key, required this.text});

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
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(color: AppColors.correct),
            ),
            const SizedBox(height: 6),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, color: AppColors.text),
            ),
          ],
        ),
      );
}
