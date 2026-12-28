import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/task.dart';
import '../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../practice_controller.dart';
import 'written_parts.dart';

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
              (constraints.maxHeight - noteSlotHeight - _lineHeight) /
                  (numbers.length + _boxFactor),
            );
          }
          row = math.max(row, 24);
          final width = math.max(minNoteSlotWidth, row * _widthFactor);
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
                    SizedBox(width: width, height: noteSlotHeight),
                    // A slot above every column but the ones, carry or not:
                    // anything else would give the answer away.
                    for (var column = columns - 1; column >= 1; column--)
                      NoteSlot(
                        key: Key('carry-$column'),
                        value: column < notes.length && notes[column] > 0
                            ? '${notes[column]}'
                            : '',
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
                      DigitBox(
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
