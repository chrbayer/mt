import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../practice_controller.dart';

/// The box an answer is typed into.
class AnswerBox extends StatelessWidget {
  final String input;
  final AnswerFeedback feedback;

  /// Marks the box the keypad is writing into, when there is more than one.
  final bool active;
  final double width;
  final double height;

  /// Size of the text, where it has to match numbers beside the box.
  final double? fontSize;

  /// Makes this the box the keypad writes into, where that is allowed.
  final VoidCallback? onTap;

  const AnswerBox({
    super.key,
    required this.input,
    required this.feedback,
    this.active = false,
    this.width = 300,
    this.height = 160,
    this.fontSize,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (border, fill, text) = switch (feedback) {
      AnswerFeedback.correct => (
        AppColors.correct,
        AppColors.correctSoft,
        AppColors.correct,
      ),
      AnswerFeedback.wrong => (
        AppColors.wrong,
        AppColors.wrongSoft,
        AppColors.wrong,
      ),
      AnswerFeedback.none => (
        active ? AppColors.primary : AppColors.divider,
        AppColors.surface,
        AppColors.text,
      ),
    };

    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: border, width: active ? 7 : 5),
        borderRadius: BorderRadius.circular(24),
      ),
      // Words go in this box too ("5 nach halb", "12,50 €"), and they have
      // to get smaller rather than run over the edge.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: height < 120 ? 8 : 18),
          child: Text(
            input,
            style: Theme.of(context).textTheme.displayLarge!
                .copyWith(color: text, height: 1, fontSize: fontSize),
          ),
        ),
      ),
    );
    if (onTap == null) return box;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: box,
    );
  }
}
