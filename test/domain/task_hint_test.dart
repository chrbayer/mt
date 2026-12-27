import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/domain/task_generator.dart';
import 'package:mathe_trainer/domain/task_hint.dart';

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
  if (hint is! StepHint) return;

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

void main() {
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
