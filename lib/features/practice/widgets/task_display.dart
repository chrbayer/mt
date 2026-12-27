import 'package:material_ui/material_ui.dart';

import '../../../domain/clock_speech.dart';
import '../../../domain/lesson.dart';
import '../../../domain/money.dart';
import '../../../domain/task.dart';
import '../../../theme/app_theme.dart';
import '../practice_controller.dart';
import 'clock_face.dart';
import 'column_task.dart';
import 'counted_pair.dart';
import 'dice_face.dart';
import 'money_piece.dart';
import 'shopping_cards.dart';
import 'picture_group.dart';
import '../../../l10n/l10n.dart';
import '../../../l10n/task_texts.dart';
import '../../../l10n/formatters.dart';

/// The task itself plus the answer box, scaled to fill the space it gets.
class TaskDisplay extends StatelessWidget {
  final Task task;
  final String input;
  final AnswerFeedback feedback;

  /// Content of the second box, for a division with remainder.
  final String secondInput;

  /// Which box the keypad is filling; the other one is drawn quietly.
  final AnswerField activeField;

  /// Called when a box is tapped, null where the boxes only follow the green
  /// key. The controller decides which tasks allow it.
  final ValueChanged<AnswerField>? onSelectField;

  /// How a counting task lays out its pictures. A property of the lesson, so
  /// it is handed in rather than read off the task.
  final PictureArrangement arrangement;

  /// Whether each group carries its own number. Also a lesson property.
  final bool showCounts;

  /// Whether the clock is read as a 24-hour time; then the part of the day
  /// is written under the face, because the hands alone cannot say it.
  final bool clock24;

  /// The coins and notes laid down so far, for [TaskForm.moneyCompose].
  final List<int> pieces;

  /// The carry notes of a written calculation, and what a tap on a slot does.
  final List<int> notes;
  final ValueChanged<int>? onTapNote;

  const TaskDisplay({
    super.key,
    required this.task,
    required this.input,
    required this.feedback,
    this.secondInput = '',
    this.activeField = AnswerField.primary,
    this.onSelectField,
    this.arrangement = PictureArrangement.row,
    this.showCounts = false,
    this.clock24 = false,
    this.pieces = const [],
    this.notes = const [],
    this.onTapNote,
  });

  VoidCallback? _select(AnswerField field) =>
      onSelectField == null ? null : () => onSelectField!(field);

  @override
  Widget build(BuildContext context) {
    // Sizes itself: scaled as a whole, the carry slots would shrink below
    // what a finger can hit.
    if (task.form == TaskForm.column) {
      return ColumnTask(
        task: task,
        input: input,
        feedback: feedback,
        notes: notes,
        onTapNote: onTapNote,
      );
    }
    // A pile takes whatever room is left, so it is not scaled with the rest.
    if (task.form == TaskForm.moneyCount ||
        task.form == TaskForm.moneyCompose) {
      return _pileTask(context);
    }
    final style = Theme.of(context).textTheme.displayLarge!;
    final twoBoxes = task.expectedSecond != null;
    final statement = taskStatement(context.l10n, task);
    // Short answers, or two of them side by side: the narrow box.
    final narrow = task.form == TaskForm.money ||
        task.form == TaskForm.clock ||
        statement != null ||
        (task.form == TaskForm.convert && twoBoxes);
    final lead = taskLead(context.l10n, task);
    final suffix = taskSuffix(context.l10n, task);
    final box = _AnswerBox(
      input: input,
      feedback: feedback,
      // With one box there is nothing to point at, so it is never singled out.
      active: twoBoxes && activeField == AnswerField.primary,
      onTap: twoBoxes ? _select(AnswerField.primary) : null,
      width: narrow ? 200 : 300,
    );

    // The gentlest forms draw a picture and put the box beside it. Nothing is
    // written as an equation, because reading one is not the point yet.
    final Widget? illustration = switch (task.form) {
      // A single heap to count: never a number, or the answer would be
      // standing right there.
      TaskForm.quantity => PictureGroup(
        count: task.a,
        picture: task.picture,
        arrangement: arrangement,
        seed: task.a * 31 + task.b,
      ),
      TaskForm.dice =>
        task.b == 0
            ? DiceFace(pips: task.a)
            : CountedPair(
                left: DiceFace(pips: task.a),
                right: DiceFace(pips: task.b),
                separator: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: Text('+', style: style.copyWith(fontSize: 72)),
                ),
                countSeparator: const Text('+'),
                leftCount: showCounts ? task.a : null,
                rightCount: showCounts ? task.b : null,
                countSize: 68,
              ),
      TaskForm.quantityAdd => CountedPair(
        left: PictureGroup(
          count: task.a,
          picture: task.picture,
          arrangement: arrangement,
          seed: task.a * 31 + task.b,
        ),
        right: PictureGroup(
          count: task.b,
          picture: task.picture,
          arrangement: arrangement,
          seed: task.b * 31 + task.a,
        ),
        separator: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text('+', style: style.copyWith(fontSize: 72)),
        ),
        countSeparator: const Text('+'),
        leftCount: showCounts ? task.a : null,
        rightCount: showCounts ? task.b : null,
        countSize: 68,
      ),
      // The divider is what makes two heaps read as two heaps, so it grows
      // with them - a cloud is far taller than a row, and a stub of a line
      // between two tall clouds separates nothing.
      // No plus between these counts: the heaps are compared, not added, and
      // a plus underneath would teach the wrong sum.
      TaskForm.compare => CountedPair(
        left: PictureGroup(
          count: task.a,
          picture: task.picture,
          arrangement: arrangement,
          seed: task.a * 31 + task.b,
        ),
        right: PictureGroup(
          count: task.b,
          picture: task.picture,
          arrangement: arrangement,
          seed: task.b * 31 + task.a,
        ),
        stretchSeparator: true,
        separator: Container(
          width: 8,
          margin: const EdgeInsets.symmetric(horizontal: 36),
          decoration: BoxDecoration(
            color: AppColors.textMuted,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        leftCount: showCounts ? task.a : null,
        rightCount: showCounts ? task.b : null,
        countSize: 68,
      ),
      // Two answers, and the first of them is a word. The pad swaps to
      // words while that box is active, so both are typed the same way.
      TaskForm.clockPhrase => _clockPhraseRow(context),
      _ => null,
    };

    if (illustration != null) {
      // The spoken time brings its own answer boxes; everything else gets
      // one placed beside the picture.
      final bringsItsOwnBox = task.form == TaskForm.clockPhrase;
      return _WithQuestion(
        question: taskQuestion(context.l10n, task),
        child: bringsItsOwnBox
            ? illustration
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [illustration, const SizedBox(width: 36), box],
              ),
      );
    }

    // "Verliebte Zahlen" is not written as a calculation: a heart between the
    // two numbers says "these belong together" without any reading.
    final row = task.form == TaskForm.partner
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${task.a}', style: style),
              const SizedBox(width: 32),
              const Icon(Icons.favorite, size: 84, color: AppColors.heart),
              const SizedBox(width: 32),
              box,
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (task.form == TaskForm.clock) ...[
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClockFace(hour: task.a, minute: task.b),
                    if (clock24) ...[
                      const SizedBox(height: 12),
                      Text(
                        dayPartName(context.l10n, task.dayPart),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(width: 44),
              ] else if (task.form == TaskForm.placeValue)
                // One part per line. Four of them in a row - "94 Einer,
                // 9 Zehner, 2 Tausender" - do not fit across a tablet at
                // this size, and shrinking the type would punish exactly the
                // tasks that are hardest to read.
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final part in placeParts(context.l10n, task))
                      Text(part, style: style.copyWith(fontSize: 54)),
                  ],
                )
              else if (statement == null)
                Text(taskPrefix(context.l10n, task), style: style),
              // The box is the next number in the row, so it stands at the
              // same distance as the numbers before it - a tighter gap made
              // it look stuck to the last one.
              if (statement == null)
                SizedBox(width: task.form == TaskForm.sequence ? 40 : 20),
              if (lead.isNotEmpty) ...[
                Text(lead, style: style.copyWith(fontSize: 60)),
                const SizedBox(width: 10),
              ],
              box,
              if (suffix.isNotEmpty) ...[
                const SizedBox(width: 20),
                Text(suffix, style: style),
              ],
              if (twoBoxes) ...[
                const SizedBox(width: 22),
                Text(
                  taskSecondLabel(context.l10n, task),
                  style: style.copyWith(fontSize: 60),
                ),
                const SizedBox(width: 22),
                _AnswerBox(
                  input: secondInput,
                  feedback: feedback,
                  active: activeField == AnswerField.second,
                  onTap: _select(AnswerField.second),
                  width: task.form == TaskForm.remainder ? 190 : 200,
                ),
                if (taskSecondUnit(context.l10n, task).isNotEmpty) ...[
                  const SizedBox(width: 16),
                  Text(
                    taskSecondUnit(context.l10n, task),
                    style: style.copyWith(fontSize: 60),
                  ),
                ],
              ],
            ],
          );

    // A 24-hour lesson has to say so: the hands look the same at 10 in the
    // morning and at 10 at night, and the word under the dial only tells
    // which of the two it is - not that the answer runs past twelve.
    final question = clock24 && task.form == TaskForm.clock
        ? context.l10n.taskClock24Question
        : taskQuestion(context.l10n, task);
    // What is asked about stands above: the price tag, the price list, the
    // two times of a span.
    final shown = switch (task.form) {
      TaskForm.change => TillPicture(price: task.b, paid: task.a),
      TaskForm.shopping || TaskForm.priceList => ShoppingCards(task: task),
      _ => statement == null
          ? null
          : Text(statement,
              textAlign: TextAlign.center,
              style: style.copyWith(fontSize: 72)),
    };
    final child = shown == null
        ? row
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              shown,
              const SizedBox(height: 28),
              row,
            ],
          );
    return _WithQuestion(question: question, child: child);
  }

  /// A pile to count with the answer below it, or the amount being laid out
  /// with the pile below.
  Widget _pileTask(BuildContext context) {
    final compose = task.form == TaskForm.moneyCompose;
    final shown = compose
        ? pieces
        : tableOrder(pileOf(context.l10n, task), task.b);
    final twoBoxes = task.expectedSecond != null;
    final unit = Theme.of(context)
        .textTheme
        .displayLarge!
        .copyWith(fontSize: 60);
    final lead = taskLead(context.l10n, task);
    final suffix = taskSuffix(context.l10n, task);
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxHeight =
            (constraints.maxHeight * 0.24).clamp(72.0, 150.0).toDouble();
        final answers = SizedBox(
          height: boxHeight,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: compose
                  ? [
                      _AnswerBox(
                        input: input.isEmpty
                            ? ''
                            : formatMoney(context.l10n, int.parse(input)),
                        feedback: feedback,
                        width: 400,
                      ),
                    ]
                  : [
                      if (lead.isNotEmpty) ...[
                        Text(lead, style: unit),
                        const SizedBox(width: 10),
                      ],
                      _AnswerBox(
                        input: input,
                        feedback: feedback,
                        active:
                            twoBoxes && activeField == AnswerField.primary,
                        onTap:
                            twoBoxes ? _select(AnswerField.primary) : null,
                        width: twoBoxes ? 200 : 240,
                      ),
                      if (suffix.isNotEmpty) ...[
                        const SizedBox(width: 20),
                        Text(suffix, style: unit),
                      ],
                      if (twoBoxes) ...[
                        const SizedBox(width: 22),
                        Text(taskSecondLabel(context.l10n, task),
                            style: unit),
                        const SizedBox(width: 22),
                        _AnswerBox(
                          input: secondInput,
                          feedback: feedback,
                          active: activeField == AnswerField.second,
                          onTap: _select(AnswerField.second),
                          width: 200,
                        ),
                        if (taskSecondUnit(context.l10n, task).isNotEmpty) ...[
                          const SizedBox(width: 16),
                          Text(taskSecondUnit(context.l10n, task),
                              style: unit),
                        ],
                      ],
                    ],
            ),
          ),
        );
        final pile = Expanded(child: MoneyPile(pieces: shown));
        return Column(
          children: [
            Text(
              taskQuestion(context.l10n, task)!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            if (compose) ...[
              answers,
              const SizedBox(height: 16),
              pile,
            ] else ...[
              pile,
              const SizedBox(height: 16),
              answers,
            ],
          ],
        );
      },
    );
  }

  /// The clock and the two boxes of a spoken time. The word box holds the
  /// primary answer and the hour box the second one; which of them stands
  /// first follows the language ([ClockSpeech.hourFirst]) - French says the
  /// hour in front of the phrase, German and English behind it. The
  /// controller fills them in the same order.
  Widget _clockPhraseRow(BuildContext context) {
    final speech = ClockSpeech.forLanguage(
      Localizations.localeOf(context).languageCode,
    );
    final phraseBox = _AnswerBox(
      input: input.isEmpty
          ? ''
          : clockPhraseLabels(context.l10n)[int.parse(input)],
      feedback: feedback,
      active: activeField == AnswerField.primary,
      onTap: _select(AnswerField.primary),
      width: 400,
    );
    final hourBox = _AnswerBox(
      input: secondInput,
      feedback: feedback,
      active: activeField == AnswerField.second,
      onTap: _select(AnswerField.second),
      width: 190,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClockFace(hour: task.a, minute: task.b),
        const SizedBox(width: 44),
        if (speech.hourFirst) ...[
          hourBox,
          const SizedBox(width: 24),
          phraseBox,
        ] else ...[
          phraseBox,
          const SizedBox(width: 24),
          hourBox,
        ],
      ],
    );
  }
}

/// Puts the spoken question above whatever the task shows, and scales the
/// whole thing down rather than letting it clip.
class _WithQuestion extends StatelessWidget {
  final String? question;
  final Widget child;

  const _WithQuestion({required this.question, required this.child});

  @override
  Widget build(BuildContext context) {
    if (question == null) {
      return FittedBox(fit: BoxFit.scaleDown, child: child);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          question!,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 30, color: AppColors.textMuted),
        ),
        const SizedBox(height: 24),
        Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, child: child),
        ),
      ],
    );
  }
}

class _AnswerBox extends StatelessWidget {
  final String input;
  final AnswerFeedback feedback;

  /// Marks the box the keypad is writing into, when there is more than one.
  final bool active;
  final double width;

  /// Makes this the box the keypad writes into, where that is allowed.
  final VoidCallback? onTap;

  const _AnswerBox({
    required this.input,
    required this.feedback,
    this.active = false,
    this.width = 300,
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
      height: 160,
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
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Text(
            input,
            style: Theme.of(context).textTheme.displayLarge!
                .copyWith(color: text, height: 1),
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
