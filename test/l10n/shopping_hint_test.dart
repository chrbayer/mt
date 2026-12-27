import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/task_hint.dart';
import 'package:mathe_trainer/l10n/hint_texts.dart';

import '../support/l10n.dart';

void main() {
  List<String> lines(int a, int b) {
    final task =
        Task(a: a, b: b, op: Operation.add, form: TaskForm.priceList);
    return hintLines(deL10n, task, hintFor(task));
  }

  test('a single thing gets no line of its own, only the sum', () {
    // One balloon at 35 ct and one ball at 3,80 €.
    expect(lines(71, 101), ['35 ct + 3,80 € = ?']);
    // Two balloons.
    expect(lines(72, 101), ['2 · 35 ct = 70 ct', '70 ct + 3,80 € = ?']);
  });
}
