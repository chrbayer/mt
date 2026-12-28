/// What the practice screen offers a child who keeps getting a task wrong:
/// a way towards the answer, as data. No Flutter dependency and no words -
/// the l10n layer turns it into text.
///
/// The one rule every hint follows: **it never contains the final answer** as
/// a finished result. The child works out the last step itself.
library;

import 'dart:math';

import 'lesson.dart';
import 'money.dart';
import 'task.dart';
import 'units.dart';

/// The hints that cannot be written as calculations and need words.
enum HintAdvice {
  /// Start at the bigger number and count on.
  countOn,

  /// Count backwards.
  countBack,

  /// Everything is taken away.
  takeAll,

  /// Times one: the other number is there just once.
  timesOne,

  /// How often the divisor fits, and what is left over.
  remainder,

  /// Count slowly, touching each picture.
  countPictures,

  /// Short hand hours, long hand minutes.
  readClock,

  /// The same, and counting goes on after noon.
  readClock24,

  /// Read the minutes, then think which hour is named.
  sayClock,

  /// Lay the biggest piece that still fits first.
  biggestPiece,
}

sealed class TaskHint {
  const TaskHint();
}

/// A hint in words.
class AdviceHint extends TaskHint {
  final HintAdvice advice;

  const AdviceHint(this.advice);
}

/// One line of a worked hint: `operands[0] op operands[1] … = result`.
///
/// A null stands for "not said". A null [result] is for the child to work out.
/// A null operand means the value of the step before; in the first step it is
/// the unknown the step is solved for ("? · 8 = 56").
class HintStep {
  final List<int?> operands;
  final Operation op;
  final int? result;

  const HintStep(this.operands, this.op, [this.result]);

  @override
  String toString() => 'HintStep($operands, ${op.name}, $result)';
}

/// Which two neighbours a number to be rounded lies between. Naming both is
/// the one place a hint mentions the answer: it is one of the two, and which
/// one is the whole exercise.
class RoundHint extends TaskHint {
  final int number;
  final int low;
  final int high;

  /// Exactly in the middle, where the rule says up.
  final bool halfway;

  const RoundHint(
    this.number, {
    required this.low,
    required this.high,
    required this.halfway,
  });
}

/// One line of a hint about times, all in minutes since midnight.
sealed class SpanLine {
  const SpanLine();
}

/// "14:15 → 15:00: 45 min". A null [minutes] is for the child.
class BetweenLine extends SpanLine {
  final int from;
  final int to;
  final int? minutes;

  const BetweenLine(this.from, this.to, [this.minutes]);
}

/// "14:15 + 1 h = 15:15". A null [end] is for the child.
class AfterLine extends SpanLine {
  final int from;
  final int minutes;
  final int? end;

  const AfterLine(this.from, this.minutes, [this.end]);
}

/// Only the minutes, where nothing runs past the hour: "40 min + 5 min = ?".
class MinutesLine extends SpanLine {
  final int first;
  final int second;
  final Operation op;

  const MinutesLine(this.first, this.op, this.second);
}

/// A way through a time span, piece by piece.
class SpanHint extends TaskHint {
  final List<SpanLine> lines;

  const SpanHint(this.lines);
}

/// What one big unit is worth, and then the calculation. No [steps] where
/// every step would already be one of the two answers: then words do it.
class ConvertHint extends TaskHint {
  final UnitPair pair;
  final List<HintStep> steps;

  const ConvertHint(this.pair, this.steps);
}

/// A written calculation column by column, ones first. Each column is its own
/// open calculation with what comes in from the right; no result digit is
/// given. It fits both ways of subtracting taught in school: the upper digit
/// has ten added where it does not suffice, and the next column takes one
/// more.
class ColumnHint extends TaskHint {
  final List<HintStep> columns;

  const ColumnHint(this.columns);
}

/// A written multiplication column by column, ones first: the digit times
/// [factor], with what comes in from the right already added. No result digit
/// is given.
class TimesHint extends TaskHint {
  final int factor;
  final List<({int digit, int carry})> columns;

  const TimesHint(this.factor, this.columns);
}

/// A written division as the numbers that are divided one after the other,
/// from the left. No digit of the quotient and no remainder of the last step.
class DivisionHint extends TaskHint {
  final int divisor;
  final List<int> partials;

  const DivisionHint(this.divisor, this.partials);
}

/// One euro or dollar is a hundred cents, then the calculation. No [steps]
/// where each would already be one of the two answers: then words do it.
class MoneyConvertHint extends TaskHint {
  final List<HintStep> steps;

  const MoneyConvertHint(this.steps);
}

/// Up to a round amount in two hops: `a + step = via`, then `via + ? =
/// target`. All in cents.
class FillHint extends TaskHint {
  final int given;
  final int via;
  final int target;

  const FillHint(this.given, this.via, this.target);
}

/// A shopping list line by line, the sum left open. All in cents.
class ShoppingHint extends TaskHint {
  final List<({int quantity, int price})> lines;

  const ShoppingHint(this.lines);
}

/// A hint as a chain of small calculations.
class StepHint extends TaskHint {
  final List<HintStep> steps;

  /// Whether the numbers are amounts in cents.
  final bool money;

  /// Whether they are whole euros or dollars, written with the sign.
  final bool units;

  const StepHint(this.steps, {this.money = false, this.units = false});
}

/// The hint for [task]. [clock24] is a property of the lesson, not of the
/// task - the hour alone cannot tell. [currency] decides which pieces a pile
/// is made of.
TaskHint hintFor(
  Task task, {
  bool clock24 = false,
  Currency currency = Currency.euro,
}) {
  final (a, b) = (task.a, task.b);
  return switch (task.form) {
    TaskForm.result => switch (task.op) {
        Operation.add => _addHint(a, b),
        Operation.sub => _subHint(a, b),
        Operation.mul => _mulHint(a, b),
        Operation.div => _divHint(a, b),
      },
    TaskForm.gap => _gapHint(task),
    TaskForm.partner => StepHint([
        HintStep([a + b, a], Operation.sub),
      ]),
    TaskForm.chain => _chainHint(task),
    TaskForm.remainder => const AdviceHint(HintAdvice.remainder),
    TaskForm.money => _moneyHint(a, b, task.op),
    // Price plus what comes back is what was handed over.
    TaskForm.change => StepHint([
        HintStep([b, null], Operation.add, a),
      ], money: true),
    TaskForm.sequence => StepHint([
        HintStep(
          [task.sequenceNumbers.last, 1],
          b == 0 ? Operation.add : Operation.sub,
        ),
      ]),
    TaskForm.placeValue => _placeValueHint(task),
    TaskForm.quantity ||
    TaskForm.dice ||
    TaskForm.compare ||
    TaskForm.quantityAdd =>
      const AdviceHint(HintAdvice.countPictures),
    TaskForm.clock => AdviceHint(
        clock24 ? HintAdvice.readClock24 : HintAdvice.readClock,
      ),
    TaskForm.clockPhrase => const AdviceHint(HintAdvice.sayClock),
    TaskForm.moneyCompose => const AdviceHint(HintAdvice.biggestPiece),
    TaskForm.rounding => _roundHint(a, b),
    // The rounding done, the calculation open.
    TaskForm.estimate => StepHint([
        HintStep(
          [roundHalfUp(a, task.c!), roundHalfUp(b, task.c!)],
          task.op,
        ),
      ]),
    TaskForm.spanMinutes => _spanMinutesHint(a, a + b),
    TaskForm.spanHours => _spanHoursHint(a, a + b),
    TaskForm.spanEnd => _spanEndHint(a, b),
    TaskForm.convert => _convertHint(task),
    TaskForm.column => _columnHint(task),
    TaskForm.writtenMulDiv => task.op == Operation.mul
        ? _timesHint(task)
        : DivisionHint(b, task.partialDividends),
    TaskForm.moneyCount => _countHint(task, currency),
    // Whole euros are just numbers.
    TaskForm.moneyWhole => task.op == Operation.add
        ? _addHint(a ~/ 100, b ~/ 100)
        : _subHint(a ~/ 100, b ~/ 100),
    TaskForm.moneyConvert => _moneyConvertHint(task),
    TaskForm.moneyFill => _fillHint(a, b),
    // The rounding done, the calculation open.
    TaskForm.moneyEstimate => StepHint([
        HintStep(
          [roundHalfUp(a, 100) ~/ 100, roundHalfUp(b, 100) ~/ 100],
          task.op,
        ),
      ], units: true),
    TaskForm.shopping || TaskForm.priceList => ShoppingHint([
        for (final line in task.purchases)
          (
            quantity: line.quantity,
            price: line.price(whole: task.form == TaskForm.shopping),
          ),
      ]),
  };
}

/// Biggest first, with running totals, at most three lines and the last one
/// open. Cents and whole units are plain numbers, mixed piles are amounts.
StepHint _countHint(Task task, Currency currency) {
  final kind = task.countKind;
  final pieces = countPile(kind, task.a, task.b, currency);
  final unit = kind == CountKind.whole ? 100 : 1;
  final values = [for (final p in pieces) p ~/ unit]
    ..sort((x, y) => y.compareTo(x));
  final last = values.length >= 4 ? 2 : 1;
  final steps = <HintStep>[];
  var next = 0;
  var total = 0;
  while (next < values.length - last) {
    final take = min(steps.isEmpty ? 3 : values.length, values.length - last - next);
    final part = values.sublist(next, next + take);
    // A first line of one piece would add nothing up.
    if (steps.isEmpty && take < 2) break;
    final sum = part.fold<int>(total, (s, v) => s + v);
    steps.add(HintStep([if (steps.isNotEmpty) total, ...part],
        Operation.add, sum));
    total = sum;
    next += take;
  }
  steps.add(HintStep(
      [if (steps.isNotEmpty) total, ...values.sublist(next)], Operation.add));
  return StepHint(steps, money: kind == CountKind.mixed);
}

MoneyConvertHint _moneyConvertHint(Task task) {
  final units = task.a ~/ 100;
  final cents = task.a % 100;
  if (task.op == Operation.mul) {
    return MoneyConvertHint([
      HintStep([units, 100], Operation.mul, cents == 0 ? null : units * 100),
      if (cents > 0) HintStep([units * 100, cents], Operation.add),
    ]);
  }
  return MoneyConvertHint([
    if (cents == 0) HintStep([null, 100], Operation.mul, task.a),
  ]);
}

/// First to the next whole euro, or else to the next ten cents; where either
/// would be the whole way, words.
TaskHint _fillHint(int given, int target) {
  for (final unit in const [100, 10]) {
    final via = (given ~/ unit + 1) * unit;
    if (given % unit != 0 && via < target) return FillHint(given, via, target);
  }
  return const AdviceHint(HintAdvice.countOn);
}

ColumnHint _columnHint(Task task) {
  final carries = task.carries;
  final lines = <HintStep>[];
  var unit = 1;
  for (var column = 0; column < task.columns; column++, unit *= 10) {
    final incoming = column == 0 ? 0 : carries[column - 1];
    final sub = task.op == Operation.sub;
    final terms = <int>[
      // The upper number of a difference always reaches this far.
      for (final (index, n) in task.summands.indexed)
        if (n >= unit)
          Task.digitAt(n, column) +
              (sub && index == 0 ? 10 * carries[column] : 0),
      if (incoming > 0) incoming,
    ];
    // "3 = ?" would be no calculation.
    if (terms.length == 1) terms.add(0);
    lines.add(HintStep(terms, task.op));
  }
  return ColumnHint(lines);
}

TimesHint _timesHint(Task task) {
  final carries = task.carries;
  return TimesHint(task.b, [
    for (var column = 0; column < task.columns; column++)
      (
        digit: Task.digitAt(task.a, column),
        carry: column == 0 ? 0 : carries[column - 1],
      ),
  ]);
}

RoundHint _roundHint(int number, int place) {
  final low = number - number % place;
  return RoundHint(
    number,
    low: low,
    high: low + place,
    halfway: number % place == place ~/ 2,
  );
}

/// The next full hour after [minute].
int _nextHour(int minute) => (minute ~/ 60 + 1) * 60;

TaskHint _spanMinutesHint(int start, int end) {
  final next = _nextHour(start);
  if (end > next) {
    return SpanHint([
      BetweenLine(start, next, next - start),
      BetweenLine(next, end),
    ]);
  }
  // Within one hour: the minutes subtracted.
  return SpanHint([
    MinutesLine(start % 60 + (end - start), Operation.sub, start % 60),
  ]);
}

SpanHint _spanHoursHint(int start, int end) {
  // Via the next full hour; from a full hour to the last one before the end.
  final via = start % 60 != 0
      ? _nextHour(start)
      : (end % 60 == 0 ? start + 60 : end - end % 60);
  return SpanHint([
    BetweenLine(start, via, via - start),
    BetweenLine(via, end),
  ]);
}

TaskHint _spanEndHint(int start, int duration) {
  SpanHint via(int minutes) => SpanHint([
        AfterLine(start, minutes, start + minutes),
        AfterLine(start + minutes, duration - minutes),
      ]);

  final rest = duration % 60;
  if (duration >= 60) {
    // Whole hours first, then the minutes.
    if (rest > 0) return via(duration - rest);
    // One hour exactly goes in two halves; adding it whole would be the
    // answer.
    return via(duration > 60 ? 60 : 30);
  }
  final next = _nextHour(start);
  if (start + duration > next) return via(next - start);
  return SpanHint([
    MinutesLine(start % 60, Operation.add, duration),
  ]);
}

ConvertHint _convertHint(Task task) {
  final pair = task.unitPair;
  final big = task.a * pair.factor;
  if (task.op == Operation.mul) {
    return ConvertHint(pair, [
      HintStep([task.a, pair.factor], Operation.mul, task.b == 0 ? null : big),
      if (task.b > 0) HintStep([big, task.b], Operation.add),
    ]);
  }
  return ConvertHint(pair, [
    // "? · 1000 = 4000"; with a rest, naming the product would name both
    // answers.
    if (task.b == 0) HintStep([null, pair.factor], Operation.mul, big),
  ]);
}

/// The value of the highest place: 100 for 345, 10 for 47, 1 below ten.
int _unitOf(int n) {
  var unit = 1;
  while (n >= unit * 10) {
    unit *= 10;
  }
  return unit;
}

/// Whether [n] is a single place: 7, 30, 200.
bool _isSinglePlace(int n) => n % _unitOf(n) == 0;

/// The nonzero places of [n], highest first: 275 gives 200, 70, 5.
List<int> _placesOf(int n) {
  final parts = <int>[];
  var rest = n;
  while (rest > 0) {
    final unit = _unitOf(rest);
    final part = rest - rest % unit;
    parts.add(part);
    rest -= part;
  }
  return parts;
}

/// [b] added to or taken from [a] one place at a time, the last step open.
StepHint _splitSecond(int a, int b, Operation op) {
  final parts = _placesOf(b);
  final steps = <HintStep>[];
  var running = a;
  for (final (index, part) in parts.indexed) {
    final next = op == Operation.add ? running + part : running - part;
    steps.add(HintStep(
      [running, part],
      op,
      index == parts.length - 1 ? null : next,
    ));
    running = next;
  }
  return StepHint(steps);
}

/// For a second operand that is a single place of ten or more (30, 200): the
/// same calculation in tens or hundreds, or the matching part of the first
/// number first. Null where neither helps.
StepHint? _singlePlaceHint(int a, int b, Operation op) {
  final unit = _unitOf(b);
  final rest = a % unit;
  final head = a - rest;
  int apply(int x, int y) => op == Operation.add ? x + y : x - y;

  if (rest == 0) {
    final small = apply(a ~/ unit, b ~/ unit);
    if (small <= 0) return null;
    return StepHint([
      HintStep([a ~/ unit, b ~/ unit], op, small),
      HintStep([small, unit], Operation.mul),
    ]);
  }
  final partial = apply(head, b);
  if (partial <= 0) return null;
  return StepHint([
    HintStep([head, b], op, partial),
    HintStep([partial, rest], Operation.add),
  ]);
}

TaskHint _addHint(int a, int b) {
  // Always from the bigger number: there is less to add.
  final big = max(a, b);
  final small = min(a, b);

  if (small >= 10) {
    if (!_isSinglePlace(small)) return _splitSecond(big, small, Operation.add);
    return _singlePlaceHint(big, small, Operation.add) ??
        const AdviceHint(HintAdvice.countOn);
  }

  final ones = big % 10;
  if (ones + small > 10) {
    // Via the ten: 8 + 5 is 8 + 2 and then 3 more.
    final toTen = 10 - ones;
    return StepHint([
      HintStep([big, toTen], Operation.add, big + toTen),
      HintStep([big + toTen, small - toTen], Operation.add),
    ]);
  }
  if (big > 10 && ones > 0) {
    return StepHint([
      HintStep([ones, small], Operation.add, ones + small),
      HintStep([big - ones, ones + small], Operation.add),
    ]);
  }
  return const AdviceHint(HintAdvice.countOn);
}

TaskHint _subHint(int a, int b) {
  if (a == b) return const AdviceHint(HintAdvice.takeAll);

  if (b >= 10) {
    if (!_isSinglePlace(b)) return _splitSecond(a, b, Operation.sub);
    return _singlePlaceHint(a, b, Operation.sub) ??
        const AdviceHint(HintAdvice.countBack);
  }

  final ones = a % 10;
  final tens = a - ones;
  if (ones < b && a > 10) {
    if (ones > 0) {
      // Via the ten: 13 - 5 is 13 - 3 and then 2 more.
      return StepHint([
        HintStep([a, ones], Operation.sub, tens),
        HintStep([tens, b - ones], Operation.sub),
      ]);
    }
    // From a round number: take it from one of the tens.
    return StepHint([
      HintStep([10, b], Operation.sub, 10 - b),
      HintStep([a - 10, 10 - b], Operation.add),
    ]);
  }
  if (ones > b && tens > 0) {
    return StepHint([
      HintStep([ones, b], Operation.sub, ones - b),
      HintStep([tens, ones - b], Operation.add),
    ]);
  }
  return const AdviceHint(HintAdvice.countBack);
}

TaskHint _mulHint(int a, int b) {
  final small = min(a, b);
  final big = max(a, b);
  if (small == 1) return const AdviceHint(HintAdvice.timesOne);

  if (big > 10) {
    final ones = big % 10;
    if (ones == 0) {
      // 30 · 4 is 3 · 4 with a nought behind it.
      final product = big ~/ 10 * small;
      return StepHint([
        HintStep([big ~/ 10, small], Operation.mul, product),
        HintStep([product, 10], Operation.mul),
      ]);
    }
    final tens = big - ones;
    return StepHint([
      HintStep([tens, small], Operation.mul, tens * small),
      HintStep([ones, small], Operation.mul, ones * small),
      HintStep([tens * small, ones * small], Operation.add),
    ]);
  }

  // The small table: a neighbouring fact that sits better.
  if (small == 2) {
    return StepHint([
      HintStep([big, big], Operation.add),
    ]);
  }
  if (big == 10) {
    // Half of ten times, twice.
    return StepHint([
      HintStep([small, 5], Operation.mul, small * 5),
      HintStep([small * 5, small * 5], Operation.add),
    ]);
  }
  if (big == 9) {
    return StepHint([
      HintStep([10, small], Operation.mul, 10 * small),
      HintStep([10 * small, small], Operation.sub),
    ]);
  }
  return StepHint([
    HintStep([small, big - 1], Operation.mul, small * (big - 1)),
    HintStep([small * (big - 1), small], Operation.add),
  ]);
}

TaskHint _divHint(int a, int b) {
  // The multiplication it undoes.
  if (a ~/ b <= 10) {
    return StepHint([
      HintStep([null, b], Operation.mul, a),
    ]);
  }
  // Ten times the divisor first, then what is left.
  final ten = 10 * b;
  return StepHint([
    HintStep([ten, b], Operation.div, 10),
    HintStep([a - ten, b], Operation.div),
    const HintStep([10, null], Operation.add),
  ]);
}

/// The inverse calculation, with its result open.
StepHint _gapHint(Task task) {
  final r = task.result;
  final (operands, op) = switch (task.op) {
    Operation.add => ([r, task.a], Operation.sub),
    Operation.sub => ([task.a, r], Operation.sub),
    Operation.mul => ([r, task.a], Operation.div),
    Operation.div => ([task.a, r], Operation.div),
  };
  return StepHint([HintStep(operands, op)]);
}

/// The point calculation first, then the rest.
StepHint _chainHint(Task task) {
  final second = task.op2!;
  final pointFirst = task.op == Operation.mul || task.op == Operation.div;
  final (x, y, point) = pointFirst
      ? (task.a, task.b, task.op)
      : (task.b, task.c!, second);
  final value = point == Operation.mul ? x * y : x ~/ y;
  // `40 − 4 · 5` is 20 - and so is `4 · 5`. Then the first step stays open.
  final shown = value == task.result ? null : value;
  return StepHint([
    HintStep([x, y], point, shown),
    pointFirst
        ? HintStep([shown, task.c!], second)
        : HintStep([task.a, shown], task.op),
  ]);
}

/// Whole euros first, then the cents.
TaskHint _moneyHint(int a, int b, Operation op) {
  final words = AdviceHint(
    op == Operation.add ? HintAdvice.countOn : HintAdvice.countBack,
  );
  if (op == Operation.sub && a == b) {
    return const AdviceHint(HintAdvice.takeAll);
  }
  int apply(int x, int y) => op == Operation.add ? x + y : x - y;

  StepHint twoSteps(int first, int second) => StepHint([
        HintStep([a, first], op, apply(a, first)),
        HintStep([apply(a, first), second], op),
      ], money: true);

  final cents = b % 100;
  final euros = b - cents;
  if (euros > 0 && cents > 0) return twoSteps(euros, cents);
  if (euros == 0) {
    // Below a euro: the tens of cents first.
    final ones = cents % 10;
    return cents > 10 && ones > 0 ? twoSteps(cents - ones, ones) : words;
  }
  // Whole euros to add: leave the cents of the first amount aside.
  final rest = a % 100;
  final head = a - rest;
  if (rest == 0 || apply(head, euros) <= 0) return words;
  return StepHint([
    HintStep([head, euros], op, apply(head, euros)),
    HintStep([apply(head, euros), rest], Operation.add),
  ], money: true);
}

/// Each named place multiplied out, and the sum left open.
StepHint _placeValueHint(Task task) {
  final steps = <HintStep>[];
  final parts = <int>[];
  var unit = 1000;
  for (final count in task.places.reversed) {
    if (count > 0) {
      parts.add(count * unit);
      // Ones are what they are; "5 · 1" would only be noise.
      if (unit > 1) {
        steps.add(HintStep([count, unit], Operation.mul, count * unit));
      }
    }
    unit ~/= 10;
  }
  steps.add(HintStep(parts, Operation.add));
  return StepHint(steps);
}

/// One way to lay [cents] out: the biggest piece that still fits, again and
/// again.
List<int> greedyPieces(int cents, [Currency currency = Currency.euro]) {
  final pieces = <int>[];
  var rest = cents;
  for (final piece in currency.padPieces.reversed) {
    while (rest >= piece) {
      pieces.add(piece);
      rest -= piece;
    }
  }
  return pieces;
}
