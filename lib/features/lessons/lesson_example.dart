import 'package:material_ui/material_ui.dart';

import '../../domain/lesson.dart';
import '../../domain/money.dart';
import '../../domain/task.dart';
import '../../domain/task_generator.dart';
import '../../domain/task_hint.dart';
import '../../theme/app_theme.dart';
import '../practice/widgets/counted_pair.dart';
import '../practice/widgets/dice_face.dart';
import '../practice/widgets/money_piece.dart';
import '../practice/widgets/picture_group.dart';
import '../../l10n/l10n.dart';
import '../../l10n/task_texts.dart';
import '../../l10n/formatters.dart';

/// One sample task per lesson, cached because the catalogue never changes.
final _examples = <String, Task>{};

/// A representative task for a lesson: `47 + 38 = ?` says far more than
/// `50 + 50`, `1 + 18` or `253 - 253`. Those all occur in the lesson itself,
/// they just make a poor advertisement for it.
Task exampleTaskFor(LessonSpec lesson, [Currency currency = Currency.euro]) =>
    _examples.putIfAbsent('${lesson.id}:${currency.name}', () {
      // A seed derived from the lesson id. With one shared seed every row of
      // the times table drew the same partner factor and the whole group
      // advertised itself with "9 x something".
      final seed = lesson.id.codeUnits
              .fold<int>(20260905, (value, unit) => value * 31 + unit) &
          0x7FFFFFFF;
      final candidates = generateTasks(
          lesson: lesson, count: 8, seed: seed, currency: currency);

      bool representative(Task task) {
        // A clock, a price or a heap of pictures is whatever it is - there is
        // no trivial version to avoid.
        // "1 h" or "1 m" reads like the trivial one.
        // A small pile fits on a tile.
        if (task.form == TaskForm.moneyCount) {
          final pile = countPile(task.countKind, task.a, task.b, currency);
          // Without a piece worth one, which reads like the trivial member.
          return pile.length <= 4 && !pile.contains(1) && !pile.contains(100);
        }
        // "1 ×" and a price of 1 read like the trivial member too.
        if (task.form == TaskForm.shopping ||
            task.form == TaskForm.priceList) {
          return task.purchases.every((line) =>
              line.quantity > 1 &&
              line.price(whole: task.form == TaskForm.shopping) ~/ 100 != 1);
        }
        if (task.form == TaskForm.spanEnd) return task.b ~/ 60 != 1;
        if (task.form == TaskForm.convert) return task.a != 1 && task.b != 0;
        // Full length numbers show the columns best.
        if (task.form == TaskForm.column) {
          return task.summands.every((n) => n >= 100);
        }
        // A nought reads like the easy member, except where it is the point.
        if (task.form == TaskForm.writtenMulDiv) {
          return lesson.mulDivKind == MulDivKind.mulZero ||
              lesson.mulDivKind == MulDivKind.divZero ||
              !'${task.a}'.contains('0');
        }
        if (task.form != TaskForm.result &&
            task.form != TaskForm.gap &&
            task.form != TaskForm.partner) {
          return true;
        }
        if (task.a == 1 || task.b == 1) return false;
        if (task.result == 0) return false;
        // For a division the answer is the quotient, so "4 : 4" is the
        // division version of "times one" - it says nothing about the row.
        // A round dividend is fine: that is what dividing by ten looks like.
        if (task.op == Operation.div) return task.result != 1;
        // A ten belongs in the example only when it is the row being drilled.
        final table = lesson.timesTable;
        if (table != null) {
          final partner = task.a == table ? task.b : task.a;
          return partner % 10 != 0;
        }
        return task.a % 10 != 0 && task.b % 10 != 0;
      }

      return candidates.firstWhere(representative,
          orElse: () => candidates.first);
    });

String _fromTo(Task task) => '${formatDigitalTime(task.a)} → '
    '${formatDigitalTime(task.spanEndMinute)}';

String exampleFor(AppLocalizations l10n, LessonSpec lesson) =>
    taskExample(l10n, exampleTaskFor(lesson, currencyOf(l10n)));

/// The sample task as it should look on a tile.
///
/// Dice get drawn rather than written: "2 Punkte" is no help to a child who
/// cannot read yet, and "Würfel 2" was no help to anyone.
class LessonExample extends StatelessWidget {
  final LessonSpec lesson;
  final double fontSize;

  /// Whether a written calculation is shown with its numbers under each
  /// other. Off where there is only room for a line.
  final bool stacked;

  const LessonExample({
    super.key,
    required this.lesson,
    this.fontSize = 27,
    this.stacked = true,
  });

  @override
  Widget build(BuildContext context) {
    final task = exampleTaskFor(lesson, currencyOf(context.l10n));

    // Every tile speaks in the same blue. The first steps draw pictures and
    // dice instead of an equation, and in black they read as a different
    // kind of thing altogether - the emoji cannot be recoloured, but their
    // numbers and the dice can.
    const ink = AppColors.primary;

    Widget plus() => Padding(
          padding: EdgeInsets.symmetric(horizontal: fontSize * 0.3),
          child: Text(
            '+',
            style: TextStyle(
              fontSize: fontSize,
              color: ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        );

    // Coins and notes as small drawings, shrunk to the tile where needed.
    Widget coins(List<int> pieces) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final piece in pieces)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: fontSize * 0.08),
                child: MoneyPiece(cents: piece, unit: fontSize / 17),
              ),
          ],
        );
    if (task.form == TaskForm.moneyCount) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: coins(tableOrder(pileOf(context.l10n, task), task.b)),
      );
    }
    if (task.form == TaskForm.moneyCompose) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              formatMoney(context.l10n, task.a),
              style: TextStyle(
                fontSize: fontSize,
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(width: fontSize * 0.4),
            coins(greedyPieces(task.a, currencyOf(context.l10n))
                .take(3)
                .toList()),
          ],
        ),
      );
    }
    if (task.form == TaskForm.shopping || task.form == TaskForm.priceList) {
      return Text(
        [
          for (final line in task.purchases)
            '${line.quantity} × ${line.item.emoji}',
        ].join('  '),
        maxLines: 1,
        style: TextStyle(
          fontSize: fontSize,
          color: ink,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    PictureGroup heap(int count, int seed) => PictureGroup(
          count: count,
          picture: task.picture,
          arrangement: lesson.arrangement,
          seed: seed,
          size: fontSize,
        );

    // The two picture variants differ only in their layout, so the tile has
    // to show it - otherwise "Reihe" and "Wolke" look like the same lesson.
    if (task.form == TaskForm.quantity) {
      return heap(task.a, task.a * 31 + task.b);
    }
    if (task.form == TaskForm.quantityAdd) {
      return CountedPair(
        left: heap(task.a, task.a * 31 + task.b),
        right: heap(task.b, task.b * 31 + task.a),
        separator: plus(),
        countSeparator: lesson.showCounts ? const Text('+') : null,
        leftCount: lesson.showCounts ? task.a : null,
        rightCount: lesson.showCounts ? task.b : null,
        countSize: fontSize * 0.85,
        countColor: ink,
      );
    }
    if (task.form == TaskForm.column && stacked) {
      final numbers = task.summands;
      Widget text(String value) => Text(
            value,
            style: TextStyle(
              fontSize: fontSize * 0.85,
              height: 1.15,
              color: ink,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          );
      // The operator keeps a column of its own on the left, however long the
      // number beside it is.
      return IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, n) in numbers.indexed)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  text(index == numbers.length - 1 ? task.opSymbol : ''),
                  SizedBox(width: fontSize * 0.5),
                  text('$n'),
                ],
              ),
            Container(height: 2.5, color: ink),
          ],
        ),
      );
    }
    // With a remainder the line is longer than a small tile: shrink it
    // rather than cut off the second question mark.
    if (task.form == TaskForm.writtenMulDiv) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          taskExample(context.l10n, task),
          maxLines: 1,
          style: TextStyle(
            fontSize: fontSize,
            color: ink,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }
    // Place value names up to four parts. On one line the tile cuts them off
    // after the second, which is where the interesting one usually sits.
    if (task.form == TaskForm.placeValue) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (final part in placeParts(context.l10n, task))
            Text(
              part,
              style: TextStyle(
                fontSize: fontSize * 0.72,
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      );
    }
    // The sample and, below it, what the box alone would not tell: which
    // place is meant, or which units the answer has.
    final below = switch (task.form) {
      TaskForm.rounding ||
      TaskForm.estimate =>
        ('${task.prefix} ?', placeNote(context.l10n, task)),
      TaskForm.moneyEstimate => (
          '${taskPrefix(context.l10n, task)} ?',
          context.l10n.taskNoteEuros,
        ),
      TaskForm.spanMinutes => (_fromTo(task), '? min'),
      TaskForm.spanHours => (_fromTo(task), '? h ? min'),
      TaskForm.spanEnd => (
          '${formatDigitalTime(task.a)} + ${formatSpan(context.l10n, task.b)}',
          '?:?',
        ),
      _ => null,
    };
    if (below != null) {
      Widget line(String text, double size) => FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              style: TextStyle(
                fontSize: size,
                color: ink,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          );
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          line(below.$1, fontSize),
          line(below.$2, fontSize * 0.72),
        ],
      );
    }
    // Both comparison lessons draw two real heaps with their numbers, the
    // same as the practice screen. Written out as text they lost the numbers
    // and, worse, the row and the cloud looked identical.
    if (task.form == TaskForm.compare) {
      return CountedPair(
        left: heap(task.a, task.a * 31 + task.b),
        right: heap(task.b, task.b * 31 + task.a),
        stretchSeparator: true,
        separator: Container(
          width: fontSize * 0.12,
          margin: EdgeInsets.symmetric(horizontal: fontSize * 0.45),
          decoration: BoxDecoration(
            color: ink,
            borderRadius: BorderRadius.circular(fontSize * 0.06),
          ),
        ),
        leftCount: lesson.showCounts ? task.a : null,
        rightCount: lesson.showCounts ? task.b : null,
        countSize: fontSize * 0.85,
        countColor: ink,
      );
    }
    if (task.form == TaskForm.dice) {
      if (task.b == 0) {
        return DiceFace(pips: task.a, size: fontSize * 1.7, color: ink);
      }
      return CountedPair(
        left: DiceFace(pips: task.a, size: fontSize * 1.7, color: ink),
        right: DiceFace(pips: task.b, size: fontSize * 1.7, color: ink),
        separator: plus(),
        countSeparator: lesson.showCounts ? const Text('+') : null,
        leftCount: lesson.showCounts ? task.a : null,
        rightCount: lesson.showCounts ? task.b : null,
        countSize: fontSize * 0.85,
        countColor: ink,
      );
    }

    return Text(
      taskExample(context.l10n, task),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: fontSize,
        color: AppColors.primary,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
