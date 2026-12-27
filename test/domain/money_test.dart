import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/money.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/domain/task_generator.dart';
import 'package:mathe_trainer/domain/task_hint.dart';

/// Many tasks of one money lesson.
List<Task> _many(String id, Currency currency) => [
      for (var seed = 0; seed < 100; seed++)
        ...generateTasks(
          lesson: lessonById(id),
          count: 20,
          seed: seed,
          currency: currency,
        ),
    ];

double _share(Iterable<Task> tasks, bool Function(Task) test) =>
    tasks.where(test).length / tasks.length;

void main() {
  test('English pays in dollars, the other four languages in euros', () {
    for (final code in ['de', 'fr', 'es', 'it', 'de_AT']) {
      expect(Currency.forLanguage(code), Currency.euro, reason: code);
    }
    for (final code in ['en', 'en_GB', 'nl']) {
      expect(Currency.forLanguage(code), Currency.usDollar, reason: code);
    }
  });

  test('there is no 2 dollar bill and no 50 or 20 cent piece in dollars', () {
    for (final cents in [20, 50, 200]) {
      expect(Currency.usDollar.hasPiece(cents), isFalse, reason: '$cents');
    }
  });

  test('every language lists the money lessons in one order', () {
    expect(lessonsInGroup(LessonGroup.money).map((l) => l.id), [
      'money_count_cents',
      'money_count_euros',
      'money_count_mixed',
      'money_compose',
      'money_whole',
      'money_comma',
      'money_add',
      'money_sub',
      'money_fill',
      'money_estimate',
      'money_change',
      'money_shopping',
      'money_price_list',
    ]);
  });

  for (final currency in Currency.values) {
    group('generated in ${currency.name}', () {
      for (final lesson in lessonsInGroup(LessonGroup.money)) {
        test('${lesson.id}: no task twice within eight', () {
          for (var seed = 0; seed < 30; seed++) {
            final keys = generateTasks(
              lesson: lesson,
              count: 50,
              seed: seed,
              currency: currency,
            ).map((t) => t.key).toList();
            for (var i = 0; i < keys.length; i++) {
              expect(keys.skip(i + 1).take(7), isNot(contains(keys[i])),
                  reason: 'seed $seed');
            }
          }
        });
      }

      for (final (id, kind) in const [
        ('money_count_cents', CountKind.cents),
        ('money_count_euros', CountKind.whole),
        ('money_count_mixed', CountKind.mixed),
      ]) {
        test('$id: the pile is the amount, from the pieces of this money', () {
          for (final task in _many(id, currency)) {
            final pile = countPile(kind, task.a, task.b, currency);
            expect(pile.fold(0, (s, p) => s + p), task.a, reason: '$task');
            expect(pile.length,
                inInclusiveRange(kind.minPieces, kind.maxPieces),
                reason: '$task');
            expect(task.a, inInclusiveRange(kind.minTotal, kind.maxTotal));
            for (final piece in pile) {
              expect(currency.hasPiece(piece), isTrue, reason: '$piece');
            }
            if (kind == CountKind.cents) {
              expect(pile.every((p) => p < 100), isTrue);
              expect(task.expected, task.a);
            } else if (kind == CountKind.whole) {
              expect(pile.every((p) => p >= 100), isTrue);
              expect(task.expected, task.a ~/ 100);
            } else {
              expect(pile.any((p) => p < 100), isTrue);
              expect(pile.any((p) => p >= 100), isTrue);
              expect(task.expected * 100 + task.expectedSecond!, task.a);
              expect(task.expectedSecond, isNot(0));
            }
            // The same picture every time it is built.
            expect(countPile(kind, task.a, task.b, currency), pile);
          }
        });

        test('$id: a task made in one money can be counted in the other', () {
          final other = currency == Currency.euro
              ? Currency.usDollar
              : Currency.euro;
          for (final task in _many(id, currency)) {
            final pile = countPile(kind, task.a, task.b, other);
            expect(pile.fold(0, (s, p) => s + p), task.a, reason: '$task');
            expect(pile.every(other.hasPiece), isTrue);
          }
        });
      }

      test('money_count_cents uses the one cent coin', () {
        final tasks = _many('money_count_cents', currency);
        expect(
            tasks.any((t) =>
                countPile(CountKind.cents, t.a, t.b, currency).contains(1)),
            isTrue);
      });

      test('money_whole: plus and minus, whole amounts up to 100', () {
        final tasks = _many('money_whole', currency);
        for (final t in tasks) {
          expect(t.a % 100 + t.b % 100, 0, reason: '$t');
          expect(t.expected, inInclusiveRange(2, 100), reason: '$t');
        }
        expect(_share(tasks, (t) => t.op == Operation.add),
            closeTo(0.5, 0.1));
      });

      test('money_comma: both ways, often with a zero in the middle', () {
        final tasks = _many('money_comma', currency);
        expect(_share(tasks, (t) => t.op == Operation.mul),
            closeTo(0.5, 0.1));
        expect(_share(tasks, (t) => t.a % 100 == 5), closeTo(0.4, 0.07));
        for (final t in tasks) {
          expect(t.a % 5, 0);
          expect(t.expectedSecond == null, t.op == Operation.mul);
        }
      });

      test('money_fill: the gap to a round sum', () {
        for (final t in _many('money_fill', currency)) {
          expect([100, 200, 500, 1000, 2000, 5000], contains(t.b));
          expect(t.a % 100, isNot(0), reason: '$t');
          expect(t.a % 5, 0);
          expect(t.expected * 100 + t.expectedSecond!, t.b - t.a);
        }
      });

      test('money_estimate: round both, half goes up, then calculate', () {
        final tasks = _many('money_estimate', currency);
        for (final t in tasks) {
          for (final amount in [t.a, t.b]) {
            expect(amount, inInclusiveRange(55, 5000), reason: '$t');
            expect(amount % 5, 0);
            expect(amount % 100, isNot(0));
          }
          final a = (t.a + 50) ~/ 100, b = (t.b + 50) ~/ 100;
          expect(t.expected, t.op == Operation.add ? a + b : a - b);
          expect(t.expected, inInclusiveRange(1, 100), reason: '$t');
          expect(t.expectedSecond, isNull);
        }
        expect(
            _share(
                tasks, (t) => t.a % 100 >= 45 && t.a % 100 <= 55),
            closeTo(0.4, 0.06));
        expect(_share(tasks, (t) => t.op == Operation.add),
            closeTo(0.5, 0.1));
        expect(
            const Task(
              a: 250,
              b: 510,
              op: Operation.add,
              form: TaskForm.moneyEstimate,
            ).expected,
            8);
      });

      for (final (id, whole, limit) in const [
        ('money_shopping', true, 6000),
        ('money_price_list', false, 3000),
      ]) {
        test('$id: two of four things, one to three of each', () {
          for (final t in _many(id, currency)) {
            final lines = t.purchases;
            expect(lines.map((l) => l.item.code).toSet(), hasLength(2));
            var total = 0;
            for (final line in lines) {
              expect(line.quantity, inInclusiveRange(1, 3));
              total += line.quantity *
                  (whole ? line.item.wholeCents : line.item.oddCents);
            }
            expect(total, lessThanOrEqualTo(limit), reason: '$t');
            expect(t.expected * 100 + (t.expectedSecond ?? 0), total);
            final shown = priceListFor(t.a, t.b);
            expect(shown.map((i) => i.code).toSet(), hasLength(4));
            expect(shown, containsAll(lines.map((l) => l.item)));
          }
        });
      }

      test('money_compose and money_change use this money', () {
        for (final t in _many('money_compose', currency)) {
          final pile = greedyPieces(t.a, currency);
          expect(pile.fold(0, (s, p) => s + p), t.a);
          expect(pile.every(currency.padPieces.contains), isTrue);
        }
        for (final t in _many('money_change', currency)) {
          expect(currency.handedAmounts, contains(t.a));
          expect(currency.hasPiece(t.a), isTrue);
        }
      });

      test('no counting tip says the total', () {
        for (final id in [
          'money_count_cents',
          'money_count_euros',
          'money_count_mixed',
        ]) {
          for (final t in _many(id, currency)) {
            final hint = hintFor(t, currency: currency);
            if (hint is! StepHint) continue;
            expect(hint.steps.last.result, isNull, reason: '$t');
            final total = id == 'money_count_euros' ? t.a ~/ 100 : t.a;
            for (final step in hint.steps) {
              expect(step.result, isNot(total), reason: '$t');
            }
          }
        }
      });
    });
  }

  test('the codes of the things on sale never move', () {
    expect(shopItems.map((i) => '${i.code}${i.emoji}').join(' '),
        '1🍎 2🍌 3🍪 4🍩 5🌻 6✏️ 7🎈 8🎲 9📕 10⚽ 11🎨 12🚗');
  });
}
