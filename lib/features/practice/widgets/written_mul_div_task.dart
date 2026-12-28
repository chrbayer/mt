/// Written multiplication and division by a single digit on the practice
/// screen. Both take their sizes from the space they get, like `ColumnTask`,
/// so that the note boxes stay large enough to tap.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/task.dart';
import '../../../domain/written_notation.dart';
import '../../../l10n/l10n.dart';
import '../../../l10n/task_texts.dart';
import '../../../theme/app_theme.dart';
import '../practice_controller.dart';
import 'answer_box.dart';
import 'written_parts.dart';

const double _maxRowHeight = 118;
const double _minRowHeight = 24;
const double _boxFactor = 1.15;
const double _widthFactor = 0.82;
const double _lineHeight = 16;

/// Width of `:`, the divisor and `=` against the row, and the air in front of
/// the quotient box.
const double _signFactor = 0.65;
const double _equalsGap = 0.14;
const double _boxGap = 10;

TextStyle _digits(BuildContext context, double row) =>
    Theme.of(context).textTheme.displayLarge!.copyWith(
          fontSize: row * 0.82,
          height: 1,
        );

Widget _cell(String text, TextStyle style, double width, double height) =>
    SizedBox(
      width: width,
      height: height,
      child: Center(child: Text(text, style: style)),
    );

/// A number times a digit, the product filled in from the ones leftwards into
/// one box more than the number has digits, so that the boxes do not tell how
/// long it is.
class WrittenTimesTask extends StatelessWidget {
  final Task task;
  final String input;
  final AnswerFeedback feedback;
  final MulNotation notation;

  /// The noted carry per column, ones first.
  final List<int?> notes;
  final int? selected;
  final ValueChanged<int>? onTapNote;

  const WrittenTimesTask({
    super.key,
    required this.task,
    required this.input,
    required this.feedback,
    this.notation = MulNotation.inLine,
    this.notes = const [],
    this.selected,
    this.onTapNote,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final number = '${task.a}';
          final boxes = task.maxAnswerDigits;
          final inLine = notation == MulNotation.inLine;
          // On one line the sign and the factor stand behind the number; the
          // result ends under the factor either way.
          final cells = inLine ? number.length + 2 : boxes;
          final lines = inLine ? 1 : 2;
          final sign = context.l10n.taskTimesSign;

          var row = math.min(
            _maxRowHeight,
            constraints.maxWidth / cells / _widthFactor,
          );
          if (constraints.hasBoundedHeight) {
            row = math.min(
              row,
              (constraints.maxHeight - noteSlotHeight - _lineHeight) /
                  (lines + _boxFactor),
            );
          }
          row = math.max(row, _minRowHeight);
          final width = math.max(minNoteSlotWidth, row * _widthFactor);
          final style = _digits(context, row);
          Widget cell(String text) => _cell(text, style, width, row);
          final blank = SizedBox(width: width * (cells - boxes));

          return SizedBox(
            width: width * cells,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (inLine)
                  Row(
                    key: const Key('times-line'),
                    children: [
                      for (final digit in number.split('')) cell(digit),
                      cell(sign),
                      cell('${task.b}'),
                    ],
                  )
                else ...[
                  Row(
                    children: [
                      cell(''),
                      for (final digit in number.split('')) cell(digit),
                    ],
                  ),
                  Row(
                    key: const Key('times-factor'),
                    children: [
                      cell(sign),
                      for (var i = 0; i < cells - 2; i++) cell(''),
                      cell('${task.b}'),
                    ],
                  ),
                ],
                Row(
                  children: [
                    blank,
                    // A box above every column but the ones, carry or not.
                    for (var column = boxes - 1; column >= 1; column--)
                      NoteSlot(
                        key: Key('carry-$column'),
                        value: column < notes.length
                            ? '${notes[column] ?? ''}'
                            : '',
                        width: width,
                        selected: selected == column,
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
                    blank,
                    for (var column = boxes - 1; column >= 0; column--)
                      DigitBox(
                        key: Key('column-$column'),
                        digit: column < input.length
                            ? input[input.length - 1 - column]
                            : '',
                        active: selected == null &&
                            column == input.length &&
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

/// A number divided by a digit, worked from the left: a note box under every
/// digit but the last for what is left over, one box for the quotient and,
/// where something is left at the end, one for the remainder below it.
class WrittenDivisionTask extends StatelessWidget {
  final Task task;
  final String input;
  final String secondInput;
  final AnswerField activeField;
  final ValueChanged<AnswerField>? onSelectField;
  final AnswerFeedback feedback;

  /// The noted remainder per digit of the dividend, from the left.
  final List<int?> notes;
  final int? selected;
  final ValueChanged<int>? onTapNote;

  const WrittenDivisionTask({
    super.key,
    required this.task,
    required this.input,
    required this.feedback,
    this.secondInput = '',
    this.activeField = AnswerField.primary,
    this.onSelectField,
    this.notes = const [],
    this.selected,
    this.onTapNote,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final number = '${task.a}';
          final length = number.length;
          final twoBoxes = task.expectedSecond != null;
          final restLabel = taskSecondLabel(context.l10n, task);
          final base = Theme.of(context).textTheme.displayLarge!;

          double labelSize(double row) => math.max(20, row * 0.38);
          double labelWidth(double row) {
            final painter = TextPainter(
              text: TextSpan(
                text: restLabel,
                style: base.copyWith(fontSize: labelSize(row)),
              ),
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(context),
            )..layout();
            final width = painter.width;
            painter.dispose();
            return width;
          }

          double cellWidth(double row) =>
              math.max(minNoteSlotWidth, row * 0.7);
          // As wide as the dividend asks for, whatever the quotient is.
          double boxWidth(double row) => row * (0.5 * length + 0.4);
          double restBoxWidth(double row) => row * 1.2;
          double rightWidth(double row) => twoBoxes
              ? math.max(
                  boxWidth(row), labelWidth(row) + 10 + restBoxWidth(row))
              : boxWidth(row);
          double totalWidth(double row) =>
              length * cellWidth(row) +
              3 * row * _signFactor +
              row * _equalsGap +
              _boxGap +
              rightWidth(row);
          double totalHeight(double row) {
            final box = row * _boxFactor;
            final left = box + noteSlotHeight;
            return twoBoxes ? math.max(left, 2 * box + 8) : left;
          }

          var row = _maxRowHeight;
          while (row > _minRowHeight &&
              (totalWidth(row) > constraints.maxWidth ||
                  (constraints.hasBoundedHeight &&
                      totalHeight(row) > constraints.maxHeight))) {
            row -= 1;
          }
          final box = row * _boxFactor;
          final cell = cellWidth(row);
          final style = _digits(context, row);
          Widget sign(String text) =>
              _cell(text, style, row * _signFactor, box);

          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (index, digit) in number.split('').indexed)
                        SizedBox(
                          key: Key('dividend-$index'),
                          child: _cell(digit, style, cell, box),
                        ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var index = 0; index < length - 1; index++)
                        NoteSlot(
                          key: Key('carry-$index'),
                          value: index < notes.length
                              ? '${notes[index] ?? ''}'
                              : '',
                          width: cell,
                          selected: selected == index,
                          label: context.l10n.divisionNoteSlot(index + 1),
                          onTap: onTapNote == null
                              ? null
                              : () => onTapNote!(index),
                        ),
                      SizedBox(width: cell),
                    ],
                  ),
                ],
              ),
              sign(task.opSymbol),
              sign('${task.b}'),
              // Close to the divisor the two read as one.
              SizedBox(width: row * _equalsGap),
              sign('='),
              const SizedBox(width: _boxGap),
              SizedBox(
                width: rightWidth(row),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnswerBox(
                      key: const Key('quotient'),
                      input: input,
                      feedback: feedback,
                      active: twoBoxes &&
                          selected == null &&
                          activeField == AnswerField.primary,
                      onTap: twoBoxes && onSelectField != null
                          ? () => onSelectField!(AnswerField.primary)
                          : null,
                      width: boxWidth(row),
                      height: box,
                      fontSize: row * 0.82,
                    ),
                    if (twoBoxes) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            restLabel,
                            style: base.copyWith(fontSize: labelSize(row)),
                          ),
                          const SizedBox(width: 10),
                          AnswerBox(
                            key: const Key('rest'),
                            input: secondInput,
                            feedback: feedback,
                            active: selected == null &&
                                activeField == AnswerField.second,
                            onTap: onSelectField == null
                                ? null
                                : () => onSelectField!(AnswerField.second),
                            width: restBoxWidth(row),
                            height: box,
                            fontSize: row * 0.82,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      );
}
