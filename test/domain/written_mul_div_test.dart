import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/domain/task_generator.dart';
import 'package:mathe_trainer/domain/task_hint.dart';
import 'package:mathe_trainer/domain/written_notation.dart';

final _ids = [
  for (final lesson in lessonsInGroup(LessonGroup.writtenMulDiv)) lesson.id,
];

final _cache = <String, List<List<Task>>>{};

List<List<Task>> _runs(String id) => _cache.putIfAbsent(
      id,
      () => [
        for (var seed = 0; seed < 200; seed++)
          generateTasks(lesson: lessonById(id), count: 50, seed: seed),
      ],
    );

List<Task> _draws(String id) => _runs(id).expand((run) => run).toList();

double _share(List<Task> tasks, bool Function(Task) test) =>
    tasks.where(test).length / tasks.length;

/// How many columns of a multiplication hand something on, worked out from
/// the running products rather than digit by digit like the code does.
int _carries(Task t) {
  var count = 0;
  for (var unit = 10; unit <= t.a * 10; unit *= 10) {
    if (unit ~/ 10 > t.a) break;
    if ((t.a % unit) * t.b >= unit) count++;
  }
  return count;
}

/// The remainders that go on to a next digit: of every leading part of the
/// number but the whole of it.
List<int> _onTheWay(Task t) {
  final digits = '${t.a}';
  return [
    for (var end = 1; end < digits.length; end++)
      // A first digit alone that is too small is not a step of its own.
      if (end > 1 || int.parse(digits[0]) >= t.b)
        int.parse(digits.substring(0, end)) % t.b,
  ];
}

String _quotient(Task t) => '${t.a ~/ t.b}';

void main() {
  test('there are twelve lessons', () {
    expect(_ids, [
      'written_mul_plain',
      'written_mul_one',
      'written_mul_more',
      'written_mul_zero',
      'written_mul_big',
      'written_div_plain',
      'written_div_carry',
      'written_div_first',
      'written_div_zero',
      'written_div_rest',
      'written_div_big',
      'written_mul_div_mixed',
    ]);
  });

  test('a digit from 2 to 9, no round hundred, the answer as computed', () {
    for (final id in _ids) {
      final big = id == 'written_mul_big' || id == 'written_div_big';
      for (final t in _draws(id)) {
        expect(t.form, TaskForm.writtenMulDiv);
        expect(t.b, inInclusiveRange(2, 9), reason: '$id $t');
        expect(t.a,
            big ? inInclusiveRange(1001, 9999) : inInclusiveRange(101, 999),
            reason: '$id $t');
        expect(t.a % 100, isNot(0), reason: '$id $t');
        final length = '${t.a}'.length;
        if (t.op == Operation.mul) {
          expect(t.expected, t.a * t.b);
          expect(t.expectedSecond, isNull);
          expect(t.entersFromRight, isTrue);
          // One box more than the number, whatever comes out.
          expect(t.maxAnswerDigits, length + 1);
          expect('${t.expected}'.length, lessThanOrEqualTo(length + 1));
          expect(t.noteSlots, [for (var i = 1; i <= length; i++) i]);
        } else {
          expect(t.expected, t.a ~/ t.b);
          expect(t.expectedSecond, t.a % t.b == 0 ? null : t.a % t.b);
          expect(t.entersFromRight, isFalse);
          expect(t.maxAnswerDigits, length);
          expect(t.noteSlots, [for (var i = 0; i < length - 1; i++) i]);
          if (id != 'written_div_rest') expect(t.a % t.b, 0, reason: '$id $t');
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
        expect(back.expectedSecond, t.expectedSecond);
        expect(back.key, t.key);
      }
    }
  });

  test('nothing comes again within eight tasks, and runs replay', () {
    for (final id in _ids) {
      for (final run in _runs(id)) {
        for (var i = 0; i < run.length; i++) {
          for (var j = i + 1; j < run.length && j <= i + 8; j++) {
            expect(run[j].key, isNot(run[i].key), reason: id);
          }
        }
      }
      final again =
          generateTasks(lesson: lessonById(id), count: 50, seed: 3);
      expect(again, _runs(id)[3]);
      // Reviewed tasks come back as they were.
      final review = _runs(id)[0].take(3).toList();
      final run = generateTasks(
          lesson: lessonById(id), count: 20, seed: 9, review: review);
      expect(run.where(review.contains), isNotEmpty);
    }
  });

  test('the single digit is spread out', () {
    for (final id in _ids) {
      final plain =
          id == 'written_mul_plain' || id == 'written_div_plain';
      // Nine as the divisor leaves no remainder on the way behind a first
      // digit that is large enough.
      final digits = plain
          ? [2, 3, 4]
          : [2, 3, 4, 5, 6, 7, 8, if (id != 'written_div_carry') 9];
      final tasks = _draws(id);
      expect(tasks.map((t) => t.b).toSet(), digits.toSet(), reason: id);
      for (final b in digits) {
        expect(_share(tasks, (t) => t.b == b),
            greaterThan(plain ? 0.12 : 0.07),
            reason: '$id $b');
      }
    }
  });

  for (final (id, fits) in <(String, bool Function(int))>[
    ('written_mul_plain', (n) => n == 0),
    ('written_mul_one', (n) => n == 1),
    ('written_mul_more', (n) => n >= 2),
    ('written_mul_zero', (n) => n >= 1),
    ('written_mul_big', (n) => n >= 2),
  ]) {
    test('$id carries as it says', () {
      for (final t in _draws(id)) {
        expect(t.op, Operation.mul);
        expect(t.carries.where((c) => c > 0).length, _carries(t),
            reason: '$t');
        expect(fits(_carries(t)), isTrue, reason: '$id $t');
      }
    });
  }

  test('times with a zero: in the tens, and the ones reach ten', () {
    for (final t in _draws('written_mul_zero')) {
      expect('${t.a}'[1], '0', reason: '$t');
      expect((t.a % 10) * t.b, greaterThanOrEqualTo(10), reason: '$t');
    }
  });

  test('plain division: every digit divides by itself', () {
    for (final t in _draws('written_div_plain')) {
      for (final d in '${t.a}'.split('').map(int.parse)) {
        expect(d % t.b, 0, reason: '$t');
        expect(d, isNot(0), reason: '$t');
      }
      expect(_quotient(t), isNot(contains('0')));
    }
  });

  test('division with something left on the way', () {
    for (final t in _draws('written_div_carry')) {
      expect(int.parse('${t.a}'[0]), greaterThanOrEqualTo(t.b));
      expect(_onTheWay(t).any((r) => r != 0), isTrue, reason: '$t');
      expect(_quotient(t), isNot(contains('0')), reason: '$t');
    }
  });

  test('division that takes two digits first', () {
    for (final t in _draws('written_div_first')) {
      expect(int.parse('${t.a}'[0]), lessThan(t.b), reason: '$t');
      expect(_quotient(t), hasLength(2), reason: '$t');
      expect(_quotient(t), isNot(contains('0')), reason: '$t');
    }
  });

  test('division with a zero in the quotient, tens or ones', () {
    final tasks = _draws('written_div_zero');
    for (final t in tasks) {
      expect(int.parse('${t.a}'[0]), greaterThanOrEqualTo(t.b), reason: '$t');
      final q = _quotient(t);
      expect(q, hasLength(3), reason: '$t');
      expect(q.substring(1).split('').where((d) => d == '0'), hasLength(1),
          reason: '$t');
    }
    expect(_share(tasks, (t) => _quotient(t)[1] == '0'), closeTo(0.7, 0.03));
  });

  test('division with remainder always has one', () {
    for (final t in _draws('written_div_rest')) {
      expect(t.a % t.b, greaterThanOrEqualTo(1), reason: '$t');
      expect(t.expectedSecond, t.a % t.b);
      // So the tip, which names every number divided, never names the rest.
      expect(t.partialDividends.last, greaterThan(t.a % t.b), reason: '$t');
    }
  });

  test('big division: exact, something left on the way', () {
    for (final t in _draws('written_div_big')) {
      expect(_onTheWay(t).any((r) => r != 0), isTrue, reason: '$t');
    }
  });

  test('mixed is half and half', () {
    final tasks = _draws('written_mul_div_mixed');
    expect(_share(tasks, (t) => t.op == Operation.mul), closeTo(0.5, 0.02));
  });

  group('partial dividends', () {
    List<int> partials(int a, int b) => Task(
            a: a, b: b, op: Operation.div, form: TaskForm.writtenMulDiv)
        .partialDividends;

    test('as worked on paper', () {
      expect(partials(852, 3), [8, 25, 12]);
      expect(partials(252, 3), [25, 12]);
      expect(partials(618, 3), [6, 1, 18]);
      expect(partials(1004, 4), [10, 20, 4]);
    });

    test('the tip names them and nothing of the answer', () {
      for (final id in _ids) {
        for (final t in _draws(id).take(500)) {
          final hint = hintFor(t);
          if (t.op == Operation.div) {
            hint as DivisionHint;
            expect(hint.partials, t.partialDividends);
            expect(hint.partials, hasLength(_quotient(t).length),
                reason: '$t');
            expect(hint.partials, everyElement(lessThan(10 * t.b)));
          } else {
            hint as TimesHint;
            expect(hint.columns, hasLength('${t.a}'.length));
          }
        }
      }
    });
  });

  test('German writes a multiplication on one line, the others stack it', () {
    expect(MulNotation.forLanguage('de'), MulNotation.inLine);
    for (final language in ['en', 'fr', 'es', 'it', 'nl']) {
      expect(MulNotation.forLanguage(language), MulNotation.stacked);
    }
  });
}
