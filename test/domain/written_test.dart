import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/group_visibility.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/school_level.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/domain/task_generator.dart';
import 'package:mathe_trainer/domain/task_hint.dart';

const _ids = [
  'written_add_plain',
  'written_add_one',
  'written_add_two',
  'written_add_three',
  'written_sub_plain',
  'written_sub_one',
  'written_sub_two',
  'written_sub_zero',
  'written_mixed',
  'written_add_10000',
  'written_sub_10000',
];

List<List<Task>> _runs(String id) => [
      for (var seed = 0; seed < 200; seed++)
        generateTasks(lesson: lessonById(id), count: 50, seed: seed),
    ];

List<Task> _draws(String id) => _runs(id).expand((run) => run).toList();

double _share(List<Task> tasks, bool Function(Task) test) =>
    tasks.where(test).length / tasks.length;

/// The crossings per column, worked out here without the code under test.
List<int> _carries(Task t) {
  final result = <int>[];
  var numbers = t.summands;
  var incoming = 0;
  while (numbers.any((n) => n > 0)) {
    final digits = [for (final n in numbers) n % 10];
    if (t.op == Operation.add) {
      incoming = (digits.fold(incoming, (x, y) => x + y)) ~/ 10;
    } else {
      incoming = digits[0] - digits[1] - incoming < 0 ? 1 : 0;
    }
    result.add(incoming);
    numbers = [for (final n in numbers) n ~/ 10];
  }
  return result;
}

int _crossings(Task t) => _carries(t).where((c) => c > 0).length;

void main() {
  test('every task keeps to the columns of its largest number', () {
    for (final id in _ids) {
      for (final t in _draws(id)) {
        final largest = t.summands.reduce((x, y) => x > y ? x : y);
        final answer = t.op == Operation.add
            ? t.summands.fold(0, (x, y) => x + y)
            : t.a - t.b;
        expect(t.form, TaskForm.column);
        expect(t.expected, answer, reason: '$id $t');
        expect(t.columns, '$largest'.length);
        expect(t.maxAnswerDigits, t.columns);
        expect('$answer'.length, lessThanOrEqualTo(t.columns), reason: '$t');
        expect(answer, greaterThanOrEqualTo(10), reason: '$id $t');
        expect(t.expectedSecond, isNull);
        expect(t.carries, _carries(t), reason: '$t ${t.c}');
        for (final (index, n) in t.summands.indexed) {
          // Only the number a zero has to be borrowed through may be 700.
          if (id == 'written_sub_zero' && index == 0) continue;
          expect(n % 100, isNot(0), reason: '$id $t');
        }
      }
    }
  });

  test('every task survives being stored', () {
    for (final id in _ids) {
      for (final t in _draws(id).take(500)) {
        final back = Task(
          a: t.a,
          b: t.b,
          c: t.c,
          op: Operation.values.byName(t.op.name),
          form: TaskForm.values.byName(t.form.name),
        );
        expect(back, t);
        expect(back.expected, t.expected);
        expect(back.key, t.key);
      }
    }
  });

  test('no calculation comes again within eight tasks', () {
    for (final id in _ids) {
      for (final run in _runs(id)) {
        for (var i = 0; i < run.length; i++) {
          for (var j = i + 1; j < run.length && j <= i + 8; j++) {
            expect(run[j].key, isNot(run[i].key), reason: id);
          }
        }
      }
    }
  });

  test('the order of summands does not make a new task', () {
    const one =
        Task(a: 123, b: 45, c: 301, op: Operation.add, form: TaskForm.column);
    const other =
        Task(a: 301, b: 123, c: 45, op: Operation.add, form: TaskForm.column);
    expect(one.key, other.key);
    expect(one.summands, [123, 45, 301]);
    const without =
        Task(a: 123, b: 45, op: Operation.add, form: TaskForm.column);
    expect(one.key, isNot(without.key));
    // A difference keeps its order.
    const sub = Task(a: 523, b: 278, op: Operation.sub, form: TaskForm.column);
    expect(sub.key, '523:278:sub:column');
  });

  for (final (id, op, crossings) in [
    ('written_add_plain', Operation.add, 0),
    ('written_add_one', Operation.add, 1),
    ('written_add_two', Operation.add, 2),
    ('written_sub_plain', Operation.sub, 0),
    ('written_sub_one', Operation.sub, 1),
    ('written_sub_two', Operation.sub, 2),
  ]) {
    test('$id crosses exactly $crossings times', () {
      final tasks = _draws(id);
      for (final t in tasks) {
        expect(t.op, op);
        expect(t.c, isNull);
        expect(t.a, inInclusiveRange(101, 999));
        expect(t.b, inInclusiveRange(11, 999));
        expect(_crossings(t), crossings, reason: '$t');
        if (crossings == 2) {
          expect(_carries(t).take(2), [1, 1], reason: '$t');
        }
      }
      expect(_share(tasks, (t) => t.b < 100), closeTo(0.2, 0.02));
      if (crossings == 1) {
        // In either column.
        expect(_share(tasks, (t) => _carries(t)[0] == 1),
            inInclusiveRange(0.3, 0.7));
      }
    });
  }

  test('three summands: a carry always, a carry of two often', () {
    final tasks = _draws('written_add_three');
    for (final t in tasks) {
      expect(t.summands, hasLength(3));
      expect(t.expected, lessThanOrEqualTo(999));
      expect(t.columns, 3);
      expect(_crossings(t), greaterThanOrEqualTo(1));
    }
    expect(_share(tasks, (t) => _carries(t).contains(2)), closeTo(0.35, 0.02));
    expect(_share(tasks, (t) => t.summands.any((n) => n < 100)),
        closeTo(0.2, 0.02));
  });

  test('minus across a zero', () {
    final tasks = _draws('written_sub_zero');
    for (final t in tasks) {
      expect(t.a ~/ 10 % 10, 0, reason: '$t');
      expect(t.b % 10, greaterThan(t.a % 10), reason: '$t');
      expect(_carries(t).take(2), [1, 1], reason: '$t');
    }
    expect(_share(tasks, (t) => t.a % 100 == 0), closeTo(1 / 3, 0.02));
    expect(_share(tasks, (t) => t.b < 100), closeTo(0.2, 0.02));
  });

  test('mixed has both operations, with and without crossings', () {
    final tasks = _draws('written_mixed');
    expect(_share(tasks, (t) => t.op == Operation.add), closeTo(0.5, 0.02));
    for (final op in [Operation.add, Operation.sub]) {
      for (final n in [0, 1, 2]) {
        expect(tasks.any((t) => t.op == op && _crossings(t) == n), isTrue,
            reason: '$op $n');
      }
    }
  });

  for (final id in ['written_add_10000', 'written_sub_10000']) {
    test('$id: four digits and at least two crossings', () {
      final tasks = _draws(id);
      for (final t in tasks) {
        expect(t.a, inInclusiveRange(1001, 9999));
        expect(t.b, inInclusiveRange(101, 9999));
        expect(t.expected, lessThanOrEqualTo(9999));
        expect(_crossings(t), greaterThanOrEqualTo(2), reason: '$t');
      }
      expect(_share(tasks, (t) => t.b < 1000), closeTo(0.5, 0.02));
    });
  }

  group('the tip', () {
    List<List<int?>> columns(Task task) => [
          for (final step in (hintFor(task) as ColumnHint).columns)
            step.operands,
        ];
    Task task(int a, int b, Operation op, [int? c]) =>
        Task(a: a, b: b, c: c, op: op, form: TaskForm.column);

    test('adds column by column with what comes in', () {
      expect(columns(task(345, 278, Operation.add)), [
        [5, 8],
        [4, 7, 1],
        [3, 2, 1],
      ]);
      expect(columns(task(345, 27, Operation.add)), [
        [5, 7],
        [4, 2, 1],
        [3, 0],
      ]);
    });

    test('subtracts in a way both methods read', () {
      expect(columns(task(523, 278, Operation.sub)), [
        [13, 8],
        [12, 7, 1],
        [5, 2, 1],
      ]);
    });

    test('carries a borrow through zeros', () {
      expect(columns(task(700, 286, Operation.sub)), [
        [10, 6],
        [10, 8, 1],
        [7, 2, 1],
      ]);
      expect(columns(task(1003, 457, Operation.sub)), [
        [13, 7],
        [10, 5, 1],
        [10, 4, 1],
        [1, 1],
      ]);
    });

    test('is never the last word on a digit', () {
      for (final id in _ids) {
        for (final t in _draws(id).take(300)) {
          for (final step in (hintFor(t) as ColumnHint).columns) {
            expect(step.result, isNull);
          }
        }
      }
    });
  });

  group('what a child sees after the update', () {
    final all = LessonGroup.values.toSet();

    test('from 2.19.0 with rounding on: the new group', () {
      final known = all.difference({LessonGroup.written});
      final visible = visibleGroups(
        hidden: known.difference({LessonGroup.upTo1000, LessonGroup.rounding}),
        known: known,
      );
      expect(visible, contains(LessonGroup.written));
    });

    // The rule measures against known groups only, and both neighbours of the
    // new one are unknown or off here: rounding did not exist, and "with
    // thousands" is off. Only a child who had that one gets the new group.
    test('from 2.18.0 up to 1000: rounding, but not yet the new group', () {
      final ten = groupsByName(groupNamesBeforeRounding);
      final visible = visibleGroups(
        hidden: ten.difference({LessonGroup.upTo1000}),
        known: ten,
      );
      expect(visible, contains(LessonGroup.rounding));
      expect(visible, isNot(contains(LessonGroup.written)));

      final further = visibleGroups(
        hidden: ten.difference(
            {LessonGroup.upTo1000, LessonGroup.withThousands}),
        known: ten,
      );
      expect(further, contains(LessonGroup.written));
    });

    test('a first-grader does not get it', () {
      final known = all.difference({LessonGroup.written});
      final grade1 = visibleGroupsFor(SchoolLevel.grade1);
      expect(
        visibleGroups(hidden: known.difference(grade1), known: known),
        isNot(contains(LessonGroup.written)),
      );
    });

    test('classes three and four start with it', () {
      for (final level in SchoolLevel.values) {
        expect(
          visibleGroupsFor(level).contains(LessonGroup.written),
          [SchoolLevel.grade3, SchoolLevel.grade4, SchoolLevel.everything]
              .contains(level),
          reason: level.name,
        );
      }
    });
  });
}
