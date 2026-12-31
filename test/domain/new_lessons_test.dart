import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/domain/task_generator.dart';
import 'package:mathe_trainer/domain/units.dart';

/// Every run of many seeds, in one list.
List<Task> draws(String id, {int count = 50}) => [
      for (var seed = 0; seed < 200; seed++)
        ...generateTasks(lesson: lessonById(id), count: count, seed: seed),
    ];

/// Half goes up - worked out here without the code under test.
int nearest(int n, int place) {
  final low = (n ~/ place) * place;
  return n - low < low + place - n ? low : low + place;
}

double share(List<Task> tasks, bool Function(Task) test) =>
    tasks.where(test).length / tasks.length;

/// What the database keeps of a task, and what the review builds from it.
Task stored(Task t) => Task(
      a: t.a,
      b: t.b,
      op: Operation.values.byName(t.op.name),
      form: TaskForm.values.byName(t.form.name),
      c: t.c,
      op2: t.op2 == null ? null : Operation.values.byName(t.op2!.name),
    );

const newLessons = [
  'round_to_tens',
  'round_to_hundreds',
  'round_mixed',
  'estimate_add_tens',
  'estimate_sub_tens',
  'estimate_add_hundreds',
  'estimate_sub_hundreds',
  'add_10000_carry',
  'sub_10000_borrow',
  'square_numbers',
  'time_h_min',
  'time_min_s',
  'time_mixed',
  'span_minutes',
  'span_hours',
  'span_end',
  'length_m_cm',
  'length_cm_mm',
  'length_km_m',
  'length_mixed',
  'weight_kg_g',
  'weight_t_kg',
];

void main() {
  test('every new task survives being stored', () {
    for (final id in newLessons) {
      for (final task in draws(id, count: 20)) {
        final back = stored(task);
        expect(back, task);
        expect(back.expected, task.expected);
        expect(back.expectedSecond, task.expectedSecond);
        expect(back.key, task.key);
      }
    }
  });

  test('no task comes twice in a row', () {
    for (final id in newLessons) {
      for (var seed = 0; seed < 50; seed++) {
        final tasks =
            generateTasks(lesson: lessonById(id), count: 50, seed: seed);
        for (var i = 1; i < tasks.length; i++) {
          expect(tasks[i].key, isNot(tasks[i - 1].key), reason: '$id/$seed');
        }
      }
    }
  });

  test('a review task is folded back in as it was', () {
    for (final id in newLessons) {
      final hard =
          generateTasks(lesson: lessonById(id), count: 3, seed: 999);
      final run = generateTasks(
          lesson: lessonById(id), count: 20, seed: 1, review: hard);
      expect(run.map((t) => t.key).toSet().intersection(
          hard.map((t) => t.key).toSet()), isNotEmpty, reason: id);
    }
  });

  bool atBorder(Task t) => t.b == 10
      ? t.a % 10 == 4 || t.a % 10 == 5
      : t.a % 100 >= 45 && t.a % 100 <= 51;

  for (final id in ['round_to_tens', 'round_to_hundreds', 'round_mixed']) {
    test('$id rounds what it should', () {
      final tasks = draws(id);
      for (final t in tasks) {
        expect(t.form, TaskForm.rounding);
        expect(t.b, isIn([10, 100]));
        expect(t.a, inInclusiveRange(1, 999));
        expect(t.a % t.b, isNot(0), reason: '$t');
        expect(t.expected, nearest(t.a, t.b), reason: '$t');
        expect(t.expected, inInclusiveRange(10, 1000), reason: '$t');
      }
      expect(share(tasks, atBorder), closeTo(0.4, 0.03));
      // Up and over the next boundary.
      expect(tasks.any((t) => t.expected == 1000 && t.b == t.place), isTrue);
    });
  }

  test('the rounding cases that matter all occur', () {
    final tens = draws('round_to_tens');
    expect(tens.any((t) => t.a == 994), isTrue);
    expect(tens.any((t) => t.a == 996 && t.expected == 1000), isTrue);
    final hundreds = draws('round_to_hundreds');
    expect(hundreds.any((t) => t.a < 100 && t.expected == 100), isTrue);
    for (final tail in [46, 48, 49, 50, 51]) {
      expect(hundreds.any((t) => t.a % 100 == tail), isTrue, reason: '$tail');
    }
    final places = draws('round_mixed').map((t) => t.b);
    expect(places.where((p) => p == 10).length / places.length,
        closeTo(0.5, 0.05));
  });

  for (final (id, op, place) in [
    ('estimate_add_tens', Operation.add, 10),
    ('estimate_sub_tens', Operation.sub, 10),
    ('estimate_add_hundreds', Operation.add, 100),
    ('estimate_sub_hundreds', Operation.sub, 100),
  ]) {
    test('$id rounds first and calculates afterwards', () {
      final tasks = draws(id);
      for (final t in tasks) {
        expect(t.form, TaskForm.estimate);
        expect(t.op, op);
        expect(t.c, place);
        expect(t.a % place, isNot(0), reason: '$t');
        expect(t.b % place, isNot(0), reason: '$t');
        final (a, b) = (nearest(t.a, place), nearest(t.b, place));
        expect(t.expected, op == Operation.add ? a + b : a - b, reason: '$t');
        expect(t.expected, inInclusiveRange(1, 1000), reason: '$t');
        if (op == Operation.sub) expect(t.a, greaterThan(t.b));
      }
    });
  }

  test('estimating differs from rounding the exact result', () {
    const task = Task(
        a: 340, b: 340, op: Operation.add, c: 100, form: TaskForm.estimate);
    expect(task.expected, 600);
  });

  for (final (id, op) in [
    ('add_10000_carry', Operation.add),
    ('sub_10000_borrow', Operation.sub),
  ]) {
    test('$id keeps four digits in front', () {
      for (final t in draws(id)) {
        expect(t.op, op);
        expect(t.a, inInclusiveRange(1000, 9999), reason: '$t');
        expect(t.b, inInclusiveRange(100, 9999), reason: '$t');
        expect(t.result, inInclusiveRange(1, 9999), reason: '$t');
      }
    });
  }

  test('the squares come as a whole before any repeats', () {
    for (var seed = 0; seed < 100; seed++) {
      final tasks = generateTasks(
          lesson: lessonById('square_numbers'), count: 50, seed: seed);
      for (final start in [0, 19]) {
        expect({for (final t in tasks.sublist(start, start + 19)) t.a},
            {for (var n = 2; n <= 20; n++) n});
      }
      for (final t in tasks) {
        expect(t.a, t.b);
        expect(t.expected, t.a * t.a);
      }
    }
  });

  test('a hard square comes first in a short run', () {
    const hard = Task(a: 17, b: 17, op: Operation.mul, form: TaskForm.result);
    for (var seed = 0; seed < 50; seed++) {
      final tasks = generateTasks(
          lesson: lessonById('square_numbers'),
          count: 5,
          seed: seed,
          review: [hard]);
      expect(tasks.first.a, 17);
    }
  });

  for (final (id, shortest, longest) in [
    ('span_minutes', 5, 55),
    ('span_hours', 65, 355),
    ('span_end', 5, 235),
  ]) {
    test('$id stays within one day', () {
      final tasks = draws(id);
      for (final t in tasks) {
        expect(t.a, inInclusiveRange(6 * 60, 22 * 60), reason: '$t');
        expect(t.a + t.b, lessThanOrEqualTo(22 * 60), reason: '$t');
        expect(t.b, inInclusiveRange(shortest, longest), reason: '$t');
        expect(t.a % 5, 0);
        expect(t.b % 5, 0);
        final end = t.a + t.b;
        final (first, second) = switch (t.form) {
          TaskForm.spanMinutes => (t.b, null),
          TaskForm.spanHours => (t.b ~/ 60, t.b % 60),
          _ => (end ~/ 60, end % 60),
        };
        expect(t.expected, first);
        expect(t.expectedSecond, second);
      }
      // About half run past the full hour.
      expect(share(tasks, (t) => t.a % 60 + t.b % 60 > 60),
          closeTo(0.5, 0.05));
    });
  }

  test('hours with no minutes left are among the spans', () {
    expect(draws('span_hours').any((t) => t.expectedSecond == 0), isTrue);
  });

  for (final (id, pairs) in [
    ('length_m_cm', {UnitPair.meterCentimeter}),
    ('length_cm_mm', {UnitPair.centimeterMillimeter}),
    ('length_km_m', {UnitPair.kilometerMeter}),
    (
      'length_mixed',
      {
        UnitPair.meterCentimeter,
        UnitPair.centimeterMillimeter,
        UnitPair.kilometerMeter,
      }
    ),
    ('weight_kg_g', {UnitPair.kilogramGram}),
    ('weight_t_kg', {UnitPair.tonneKilogram}),
  ]) {
    test('$id converts both ways', () {
      final tasks = draws(id);
      expect({for (final t in tasks) t.unitPair}, pairs);
      for (final t in tasks) {
        final total = t.a * t.unitPair.factor + t.b;
        expect(total, inInclusiveRange(1, 9999), reason: '$t');
        expect(t.a, greaterThan(0));
        expect(t.b, inInclusiveRange(0, t.unitPair.factor - 1));
        if (t.op == Operation.mul) {
          expect(t.expected, total);
          expect(t.expectedSecond, isNull);
        } else {
          expect(t.op, Operation.div);
          expect(t.expected, total ~/ t.unitPair.factor);
          expect(t.expectedSecond,
              total % t.unitPair.factor == 0 ? null : t.b);
        }
      }
      expect(share(tasks, (t) => t.op == Operation.mul), closeTo(0.5, 0.02));
      // A zero inside the number: 305 cm, 2050 m.
      expect(
        share(
            tasks,
            (t) =>
                t.b > 0 &&
                RegExp(r'^[1-9]+0+[1-9]').hasMatch('${t.smallAmount}')),
        greaterThanOrEqualTo(0.25),
      );
      expect(tasks.any((t) => t.b == 0), isTrue);
    });
  }

  for (final (id, pairs) in [
    ('time_h_min', {UnitPair.hourMinute}),
    ('time_min_s', {UnitPair.minuteSecond}),
    ('time_mixed', {UnitPair.hourMinute, UnitPair.minuteSecond}),
  ]) {
    test('$id converts time both ways', () {
      final tasks = draws(id);
      expect({for (final t in tasks) t.unitPair}, pairs);
      for (final t in tasks) {
        expect(t.unitPair.factor, 60);
        expect(t.a, inInclusiveRange(1, 6), reason: '$t');
        expect(t.b, inInclusiveRange(0, 59), reason: '$t');
        final total = t.a * 60 + t.b;
        if (t.op == Operation.mul) {
          expect(t.expected, total);
          expect(t.expectedSecond, isNull);
        } else {
          expect(t.op, Operation.div);
          expect(t.expected, t.a);
          expect(t.expectedSecond, t.b == 0 ? null : t.b);
        }
      }
      expect(share(tasks, (t) => t.op == Operation.mul), closeTo(0.5, 0.02));
      // One-digit minutes or seconds: 1 h 5 min is 65, not 105.
      expect(share(tasks, (t) => t.b > 0 && t.b < 10),
          greaterThanOrEqualTo(0.25));
      expect(tasks.any((t) => t.b == 0), isTrue);
    });
  }

  test('the unit codes are fixed', () {
    expect(
        [for (final p in UnitPair.values) p.code], [0, 1, 2, 3, 4, 5, 6]);
    expect(UnitPair.byCode(2), UnitPair.kilometerMeter);
  });

  test('a span under an hour never starts on the full hour', () {
    for (final id in ['span_minutes', 'span_end']) {
      for (var seed = 0; seed < 40; seed++) {
        final tasks = generateTasks(
            lesson: lessonById(id), count: 50, seed: seed);
        for (final task in tasks.where((task) => task.b < 60)) {
          expect(task.a % 60, isNot(0), reason: '$id: ${task.a} + ${task.b}');
        }
      }
    }
  });
}
