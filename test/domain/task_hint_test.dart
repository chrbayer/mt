import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/money.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/domain/task_generator.dart';
import 'package:mathe_trainer/domain/task_hint.dart';
import 'package:mathe_trainer/domain/units.dart';

int _apply(Operation op, int x, int y) => switch (op) {
      Operation.add => x + y,
      Operation.sub => x - y,
      Operation.mul => x * y,
      Operation.div => x ~/ y,
    };

/// What the child is after: the number at the end of the calculation. Money is
/// counted in cents.
int _goal(Task task) => switch (task.form) {
      TaskForm.money || TaskForm.change => task.result,
      // A pile of whole euros is added up in euros, a mixed one in cents.
      TaskForm.moneyCount => switch (task.countKind) {
          CountKind.cents || CountKind.mixed => task.a,
          CountKind.whole => task.a ~/ 100,
        },
      // The small amounts are written out in cents, and cents to euros asks
      // for the euros.
      TaskForm.moneyConvert => task.expected,
      _ => task.expected,
    };

/// Works through the steps the way a child would, checking every closed one
/// and returning what the open places lead to.
int _solve(StepHint hint) {
  int? previous;
  for (final step in hint.steps) {
    final operands = [...step.operands];
    final unknown = operands.indexOf(null);
    int value;
    if (unknown >= 0 && previous == null) {
      // "? · 8 = 56", "150 + ? = 200": the unknown is what is solved for.
      final result = step.result!;
      final other = operands[1 - unknown]!;
      value = switch (step.op) {
        Operation.mul => result ~/ other,
        Operation.add => result - other,
        _ => throw StateError('unexpected unknown in $step'),
      };
      operands[unknown] = value;
      expect(_apply(step.op, operands[0]!, operands[1]!), result,
          reason: '$step');
    } else {
      final filled = [for (final o in operands) o ?? previous!];
      value = filled.reduce((x, y) => _apply(step.op, x, y));
      if (step.op == Operation.div) {
        expect(filled[0] % filled[1], 0, reason: '$step');
      }
      expect(value, greaterThanOrEqualTo(0), reason: '$step');
      if (step.result != null) expect(value, step.result, reason: '$step');
    }
    previous = value;
  }
  return previous!;
}

void _check(Task task, {bool clock24 = false}) {
  final hint = hintFor(task, clock24: clock24);
  final label = '$task c=${task.c} op2=${task.op2}';
  switch (hint) {
    case RoundHint():
      // The one exception to "never the answer": both neighbours are named,
      // and the answer is one of the two. It is named nowhere else.
      expect(hint.number, task.a, reason: label);
      expect(hint.high - hint.low, task.b, reason: label);
      expect(hint.number, greaterThan(hint.low), reason: label);
      expect(hint.number, lessThan(hint.high), reason: label);
      expect([hint.low, hint.high], contains(task.expected), reason: label);
      expect(hint.halfway, hint.number - hint.low == hint.high - hint.number,
          reason: label);
      return;
    case SpanHint():
      _checkSpan(task, hint);
      return;
    case ConvertHint():
      _checkConvert(task, hint);
      return;
    case AdviceHint():
      return;
    case MoneyConvertHint():
      _checkMoneyConvert(task, hint);
      return;
    case FillHint():
      _checkFill(task, hint);
      return;
    case ShoppingHint():
      _checkShopping(task, hint);
      return;
    case ColumnHint():
      _checkColumn(task, hint);
      return;
    case TimesHint():
      _checkTimes(task, hint);
      return;
    case DivisionHint():
      _checkDivision(task, hint);
      return;
    case StepHint():
      break;
  }

  expect(hint.steps, isNotEmpty, reason: label);
  expect(_solve(hint), _goal(task), reason: '$label ${hint.steps}');

  // The last step is never finished for the child, unless it is the one whose
  // unknown is asked for.
  final last = hint.steps.last;
  if (!last.operands.contains(null)) {
    expect(last.result, isNull, reason: '$label ${hint.steps}');
  }
  // No finished result anywhere is the answer. A step with an unknown is not
  // finished: "? · 8 = 56" says the dividend, not the answer.
  for (final step in hint.steps) {
    if (step.result == null || step.operands.contains(null)) continue;
    expect(step.result, isNot(_goal(task)), reason: '$label ${hint.steps}');
  }
}

void _checkMoneyConvert(Task task, MoneyConvertHint hint) {
  final label = '$task';
  if (task.op == Operation.mul) {
    expect(_solve(StepHint(hint.steps)), task.expected, reason: label);
    expect(hint.steps.last.result, isNull, reason: label);
    for (final step in hint.steps) {
      expect(step.result, isNot(task.expected), reason: label);
    }
  } else if (task.a % 100 == 0) {
    expect(_solve(StepHint(hint.steps)), task.expected, reason: label);
  } else {
    expect(hint.steps, isEmpty, reason: label);
  }
}

/// Both hops are true, and neither is the whole way.
void _checkFill(Task task, FillHint hint) {
  final label = '$task';
  expect(hint.given, task.a, reason: label);
  expect(hint.target, task.b, reason: label);
  expect(hint.via, greaterThan(task.a), reason: label);
  expect(hint.via, lessThan(task.b), reason: label);
  expect(hint.via - task.a, isNot(task.moneyAnswer), reason: label);
  expect(task.b - hint.via, isNot(task.moneyAnswer), reason: label);
}

/// The lines are the shopping list, and their sum is the price.
void _checkShopping(Task task, ShoppingHint hint) {
  final label = '$task';
  expect(hint.lines, hasLength(2), reason: label);
  var total = 0;
  for (final line in hint.lines) {
    expect(line.quantity * line.price, lessThan(task.shoppingTotal),
        reason: label);
    total += line.quantity * line.price;
  }
  expect(total, task.shoppingTotal, reason: label);
}

/// Working the columns through from the right, as a child would, has to give
/// the answer - digit by digit, and with nothing of it said beforehand.
void _checkColumn(Task task, ColumnHint hint) {
  final label = '${task.summands} ${task.op.name}';
  expect(hint.columns, hasLength(task.columns), reason: label);
  var answer = 0;
  var unit = 1;
  var incoming = 0;
  for (final step in hint.columns) {
    expect(step.result, isNull, reason: label);
    expect(step.op, task.op, reason: label);
    expect(step.operands.length, greaterThanOrEqualTo(2), reason: label);
    final terms = step.operands.cast<int>();
    final value = terms.skip(1).fold<int>(
        terms.first, (x, y) => _apply(step.op, x, y));
    expect(value, greaterThanOrEqualTo(0), reason: '$label $step');
    answer += value % 10 * unit;
    unit *= 10;
    // What came in from the right is written into the calculation.
    if (incoming > 0) {
      expect(terms.skip(1), contains(incoming), reason: '$label $step');
    }
    incoming = task.op == Operation.add
        ? value ~/ 10
        : (terms.first >= 10 ? 1 : 0);
  }
  expect(answer, task.expected, reason: '$label ${hint.columns}');
}

/// Working the columns through from the right gives the product digit by
/// digit, with what comes in already said and no digit of it given.
void _checkTimes(Task task, TimesHint hint) {
  final label = '${task.a} · ${task.b}';
  expect(hint.factor, task.b, reason: label);
  expect(hint.columns, hasLength('${task.a}'.length), reason: label);
  var answer = 0;
  var unit = 1;
  var carry = 0;
  var rest = task.a;
  for (final column in hint.columns) {
    expect(column.digit, rest % 10, reason: label);
    expect(column.carry, carry, reason: label);
    final value = column.digit * hint.factor + column.carry;
    answer += value % 10 * unit;
    carry = value ~/ 10;
    rest ~/= 10;
    unit *= 10;
  }
  expect(answer + carry * unit, task.a * task.b, reason: label);
}

/// Dividing the named numbers one after the other gives the quotient digit by
/// digit and the remainder, neither of which is said.
void _checkDivision(Task task, DivisionHint hint) {
  final label = '${task.a} : ${task.b}';
  expect(hint.divisor, task.b, reason: label);
  final digits = '${task.a}'.split('').map(int.parse).toList();
  // A first digit that is too small is taken with the second.
  var next = 1;
  var expected = digits[0];
  if (expected < task.b) expected = expected * 10 + digits[next++];
  var quotient = 0;
  for (final (index, partial) in hint.partials.indexed) {
    expect(partial, expected, reason: '$label step $index');
    quotient = quotient * 10 + partial ~/ task.b;
    expect(partial ~/ task.b, lessThanOrEqualTo(9), reason: label);
    if (next < digits.length) {
      expected = partial % task.b * 10 + digits[next++];
    } else {
      expect(index, hint.partials.length - 1, reason: label);
      expect(partial % task.b, task.a % task.b, reason: label);
    }
  }
  expect(quotient, task.a ~/ task.b, reason: label);
}

void _checkSpan(Task task, SpanHint hint) {
  final label = '$task';
  final end = task.a + task.b;
  expect(hint.lines, isNotEmpty, reason: label);
  // Whatever is closed is true, and only the last line is left open.
  for (final (index, line) in hint.lines.indexed) {
    final last = index == hint.lines.length - 1;
    switch (line) {
      case BetweenLine(:final from, :final to, :final minutes):
        expect(minutes == null, last, reason: label);
        if (minutes != null) {
          expect(minutes, to - from, reason: label);
          // No part that is the whole answer.
          expect(minutes, isNot(task.b), reason: label);
        }
        if (last) expect(to, end, reason: label);
      case AfterLine(:final from, :final minutes, end: final closed):
        expect(closed == null, last, reason: label);
        if (closed != null) {
          expect(closed, from + minutes, reason: label);
          expect(closed, isNot(end), reason: label);
        }
        if (last) expect(from + minutes, end, reason: label);
      case MinutesLine(:final first, :final second, :final op):
        expect(last, isTrue, reason: label);
        expect(_apply(op, first, second),
            task.form == TaskForm.spanMinutes ? task.b : task.a % 60 + task.b,
            reason: label);
    }
  }
  // The lines connect: each one starts where the one before stopped.
  if (hint.lines.length == 2) {
    final (first, second) = (hint.lines[0], hint.lines[1]);
    if (first is BetweenLine && second is BetweenLine) {
      expect(first.from, task.a, reason: label);
      expect(second.from, first.to, reason: label);
    }
    if (first is AfterLine && second is AfterLine) {
      expect(first.from, task.a, reason: label);
      expect(second.from, first.end, reason: label);
    }
  }
}

void _checkConvert(Task task, ConvertHint hint) {
  final label = '$task c=${task.c}';
  expect(hint.pair, task.unitPair, reason: label);
  if (task.op == Operation.mul) {
    expect(_solve(StepHint(hint.steps)), task.expected, reason: label);
    expect(hint.steps.last.result, isNull, reason: label);
    for (final step in hint.steps) {
      expect(step.result, isNot(task.expected), reason: label);
    }
  } else if (task.b == 0) {
    expect(_solve(StepHint(hint.steps)), task.expected, reason: label);
  } else {
    // Either of the two answers would be in any step, so there is none.
    expect(hint.steps, isEmpty, reason: label);
  }
}

void main() {
  test('every span and every conversion gets a true hint', () {
    for (var start = 6 * 60; start <= 20 * 60; start += 5) {
      for (var duration = 5; duration <= 355; duration += 5) {
        for (final form in [
          if (duration <= 55) TaskForm.spanMinutes,
          if (duration >= 65) TaskForm.spanHours,
          TaskForm.spanEnd,
        ]) {
          _check(Task(a: start, b: duration, op: Operation.add, form: form));
        }
      }
    }
    for (final pair in UnitPair.values) {
      for (var a = 1; a <= 12; a++) {
        for (var b = 0; b < pair.factor; b += 1) {
          for (final op in [Operation.mul, Operation.div]) {
            _check(Task(
                a: a, b: b, op: op, c: pair.code, form: TaskForm.convert));
          }
        }
      }
    }
  });

  test('the examples of the new hints', () {
    final round = hintFor(
            const Task(a: 350, b: 100, op: Operation.add, form: TaskForm.rounding))
        as RoundHint;
    expect((round.low, round.high, round.halfway), (300, 400, true));
    final estimate = hintFor(const Task(
        a: 398,
        b: 205,
        c: 100,
        op: Operation.add,
        form: TaskForm.estimate)) as StepHint;
    expect('${estimate.steps.single}', 'HintStep([400, 200], add, null)');
    final span = hintFor(const Task(
        a: 14 * 60 + 15,
        b: 60,
        op: Operation.add,
        form: TaskForm.spanEnd)) as SpanHint;
    expect(span.lines, hasLength(2));
  });

  test('every task of the whole catalogue gets a true hint', () {
    for (final lesson in lessonCatalog) {
      for (var seed = 0; seed < 40; seed++) {
        for (final task
            in generateTasks(lesson: lesson, count: 50, seed: seed)) {
          _check(task, clock24: lesson.clock24);
        }
      }
    }
  });

  test('every small calculation, not only the drawn ones', () {
    for (var a = 0; a <= 120; a++) {
      for (var b = 0; b <= 120; b++) {
        _check(Task(a: a, b: b, op: Operation.add, form: TaskForm.result));
        if (b <= a) {
          _check(Task(a: a, b: b, op: Operation.sub, form: TaskForm.result));
        }
      }
    }
    for (var a = 1; a <= 30; a++) {
      for (var b = 1; b <= 10; b++) {
        _check(Task(a: a, b: b, op: Operation.mul, form: TaskForm.result));
        _check(Task(a: a * b, b: b, op: Operation.div, form: TaskForm.result));
      }
    }
  });

  List<String> steps(Task task) =>
      (hintFor(task) as StepHint).steps.map((s) => '$s').toList();

  Task result(int a, Operation op, int b) =>
      Task(a: a, b: b, op: op, form: TaskForm.result);

  test('the examples', () {
    expect(steps(result(47, Operation.add, 25)), [
      'HintStep([47, 20], add, 67)',
      'HintStep([67, 5], add, null)',
    ]);
    expect(steps(result(5, Operation.add, 8)), [
      'HintStep([8, 2], add, 10)',
      'HintStep([10, 3], add, null)',
    ]);
    expect(steps(result(13, Operation.sub, 5)), [
      'HintStep([13, 3], sub, 10)',
      'HintStep([10, 2], sub, null)',
    ]);
    expect(steps(result(7, Operation.mul, 8)), [
      'HintStep([7, 7], mul, 49)',
      'HintStep([49, 7], add, null)',
    ]);
    expect(steps(result(14, Operation.mul, 6)), [
      'HintStep([10, 6], mul, 60)',
      'HintStep([4, 6], mul, 24)',
      'HintStep([60, 24], add, null)',
    ]);
    expect(steps(result(30, Operation.mul, 4)), [
      'HintStep([3, 4], mul, 12)',
      'HintStep([12, 10], mul, null)',
    ]);
    expect(steps(result(56, Operation.div, 8)), [
      'HintStep([null, 8], mul, 56)',
    ]);
    expect(steps(result(96, Operation.div, 6)), [
      'HintStep([60, 6], div, 10)',
      'HintStep([36, 6], div, null)',
      'HintStep([10, null], add, null)',
    ]);
  });

  test('a point result that happens to be the answer stays open', () {
    // 40 − 4 · 5 = 20, and so is 4 · 5.
    const task = Task(
      a: 40,
      b: 4,
      c: 5,
      op: Operation.sub,
      op2: Operation.mul,
      form: TaskForm.chain,
    );
    expect(steps(task), [
      'HintStep([4, 5], mul, null)',
      'HintStep([40, null], sub, null)',
    ]);
  });

  test('the pieces laid out add up to the amount', () {
    for (var cents = 5; cents <= 10000; cents += 5) {
      expect(greedyPieces(cents).fold<int>(0, (s, p) => s + p), cents);
    }
  });
}
