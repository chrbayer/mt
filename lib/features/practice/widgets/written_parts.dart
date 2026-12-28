/// What the written calculations share: the small note box and the box for
/// one digit of an answer.
library;

import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../practice_controller.dart';

/// Height of a row of note boxes; a finger needs 48 dp.
const double noteSlotHeight = 50;
const double minNoteSlotWidth = 52;

/// A small box for a carry or a remainder. The child's own note: nothing in
/// it is checked.
class NoteSlot extends StatelessWidget {
  /// What is noted, empty for nothing.
  final String value;
  final double width;
  final String label;

  /// Whether the next digit typed goes in here.
  final bool selected;
  final VoidCallback? onTap;

  const NoteSlot({
    super.key,
    required this.value,
    required this.width,
    required this.label,
    this.selected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: label,
        value: value,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: width,
            height: noteSlotHeight,
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.14)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.starEmpty,
                    width: selected ? 4 : 2,
                  ),
                ),
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 28,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// One column of an answer that is written digit by digit.
class DigitBox extends StatelessWidget {
  final String digit;
  final bool active;
  final AnswerFeedback feedback;
  final double width;
  final double height;
  final TextStyle style;

  const DigitBox({
    super.key,
    required this.digit,
    required this.active,
    required this.feedback,
    required this.width,
    required this.height,
    required this.style,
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
    return SizedBox(
      width: width,
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(color: border, width: active ? 5 : 3),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(digit, style: style.copyWith(color: text)),
        ),
      ),
    );
  }
}
