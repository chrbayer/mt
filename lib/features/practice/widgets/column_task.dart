import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/task.dart';
import '../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../practice_controller.dart';

/// Height of the row of carry slots; a finger needs 48 dp.
const double _slotHeight = 50;
const double _minSlotWidth = 52;
const double _lineHeight = 16;

/// Height of one number row at its largest, and of an answer box against it.
const double _maxRowHeight = 118;
const double _boxFactor = 1.15;
const double _widthFactor = 0.82;

/// A written calculation: the numbers under each other in digit columns, the
/// operator left of the last one, a row of carry slots, the line and one
/// answer box per column.
///
/// It takes its sizes from the space it gets instead of being scaled down as
/// a whole, so that the carry slots stay large enough to tap.
class ColumnTask extends StatelessWidget {
  final Task task;

  /// The digits typed so far, the ones at the right end.
  final String input;
  final AnswerFeedback feedback;

  /// The noted carry per column, ones first.
  final List<int> notes;
  final ValueChanged<int>? onTapNote;

  const ColumnTask({
    super.key,
    required this.task,
    required this.input,
    required this.feedback,
    this.notes = const [],
    this.onTapNote,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final numbers = task.summands;
          final columns = task.columns;
          // One more column for the operator.
          var row = math.min(
            _maxRowHeight,
            (constraints.maxWidth / (columns + 1)) / _widthFactor,
          );
          if (constraints.hasBoundedHeight) {
            row = math.min(
              row,
              (constraints.maxHeight - _slotHeight - _lineHeight) /
                  (numbers.length + _boxFactor),
            );
          }
          row = math.max(row, 24);
          final width = math.max(_minSlotWidth, row * _widthFactor);
          final style = Theme.of(context).textTheme.displayLarge!.copyWith(
                fontSize: row * 0.82,
                height: 1,
              );

          Widget cell(String text, {double? height}) => SizedBox(
                width: width,
                height: height ?? row,
                child: Center(child: Text(text, style: style)),
              );

          return SizedBox(
            width: width * (columns + 1),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (index, n) in numbers.indexed)
                  Row(
                    children: [
                      cell(index == numbers.length - 1 ? task.opSymbol : ''),
                      for (var column = columns - 1; column >= 0; column--)
                        cell(column < '$n'.length
                            ? '${Task.digitAt(n, column)}'
                            : ''),
                    ],
                  ),
                Row(
                  children: [
                    SizedBox(width: width, height: _slotHeight),
                    // A slot above every column but the ones, carry or not:
                    // anything else would give the answer away.
                    for (var column = columns - 1; column >= 1; column--)
                      _CarrySlot(
                        key: Key('carry-$column'),
                        value: column < notes.length ? notes[column] : 0,
                        width: width,
                        label: context.l10n.columnNoteSlot(column + 1),
                        onTap: onTapNote == null
                            ? null
                            : () => onTapNote!(column),
                      ),
                    SizedBox(width: width),
                  ],
                ),
                Container(
                  height: 5,
                  margin: const EdgeInsets.symmetric(
                      vertical: (_lineHeight - 5) / 2),
                  color: AppColors.text,
                ),
                Row(
                  children: [
                    SizedBox(width: width),
                    for (var column = columns - 1; column >= 0; column--)
                      _DigitBox(
                        key: Key('column-$column'),
                        digit: column < input.length
                            ? input[input.length - 1 - column]
                            : '',
                        active: column == input.length &&
                            feedback != AnswerFeedback.correct,
                        feedback: feedback,
                        width: width,
                        height: row * _boxFactor,
                        style: style,
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      );
}

class _CarrySlot extends StatelessWidget {
  final int value;
  final double width;
  final String label;
  final VoidCallback? onTap;

  const _CarrySlot({
    super.key,
    required this.value,
    required this.width,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        value: value == 0 ? '' : '$value',
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: width,
            height: _slotHeight,
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.starEmpty, width: 2),
                ),
                child: Text(
                  value == 0 ? '' : '$value',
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

class _DigitBox extends StatelessWidget {
  final String digit;
  final bool active;
  final AnswerFeedback feedback;
  final double width;
  final double height;
  final TextStyle style;

  const _DigitBox({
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
