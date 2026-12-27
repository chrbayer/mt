import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mathe_trainer/data/db/app_database.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/money.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/features/practice/practice_screen.dart';
import 'package:mathe_trainer/features/practice/widgets/money_piece.dart';
import 'package:mathe_trainer/features/practice/widgets/shopping_cards.dart';
import 'package:mathe_trainer/features/practice/widgets/task_display.dart';
import 'package:mathe_trainer/l10n/app_localizations.dart';
import 'package:mathe_trainer/providers.dart';
import 'package:mathe_trainer/theme/app_theme.dart';

import '../support/real_font.dart';

/// WCAG contrast ratio of two opaque colours.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUpAll(loadRealFont);
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)]);
    final users = container.read(userRepositoryProvider);
    final id = await users.createUser(name: 'Mia', avatar: '🦊', colorIndex: 0);
    container
        .read(activeUserProvider.notifier)
        .select((await users.findUser(id))!);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('every piece can be read on its own face', () {
    for (final currency in Currency.values) {
      for (final cents in {
        ...currency.coins,
        ...currency.padPieces,
        ...currency.handedAmounts,
      }) {
        final style = MoneyStyle.of(currency, cents);
        expect(_contrast(MoneyStyle.ink, style.face),
            greaterThanOrEqualTo(4.5),
            reason: '$currency $cents');
      }
    }
  });

  test('coins keep the size order of the real ones', () {
    List<int> bySize(Currency currency) => currency.coins.toList()
      ..addAll(currency == Currency.euro ? const [100, 200] : const [])
      ..sort((a, b) => moneySize(currency, a)
          .width
          .compareTo(moneySize(currency, b).width));
    expect(bySize(Currency.euro), [1, 2, 10, 5, 20, 100, 50, 200]);
    expect(bySize(Currency.usDollar), [10, 1, 5, 25]);
  });

  Future<void> pump(WidgetTester tester, String id,
      {String lang = 'de', int taskCount = 10, Size? size}) async {
    tester.view.physicalSize = size ?? const Size(960, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale(lang),
        theme: buildAppTheme(),
        home: PracticeScreen(
            lesson: lessonById(id), taskCount: taskCount, seed: 4),
      ),
    ));
    await tester.pumpAndSettle();
  }

  TaskDisplay display(WidgetTester tester) =>
      tester.widget<TaskDisplay>(find.byType(TaskDisplay));

  Task task(WidgetTester tester) => display(tester).task;

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pump(const Duration(milliseconds: 20));
  }

  Future<void> type(WidgetTester tester, int value) async {
    for (final digit in '$value'.split('')) {
      await tap(tester, 'digit-$digit');
    }
  }

  List<int> drawn(WidgetTester tester) => [
        for (final piece in tester.widgetList<MoneyPiece>(find.descendant(
            of: find.byType(TaskDisplay), matching: find.byType(MoneyPiece))))
          piece.cents,
      ];

  /// Answers the task on screen and lets the next one arrive.
  Future<void> answer(WidgetTester tester, int first, int? second) async {
    await type(tester, first);
    if (second != null) {
      await tap(tester, 'submit');
      await type(tester, second);
    }
    await tap(tester, 'submit');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  }

  group('counting on the practice screen', () {
    for (final lang in ['de', 'en']) {
      for (final id in [
        'money_count_cents',
        'money_count_euros',
        'money_count_mixed',
      ]) {
        testWidgets('$id in $lang: the drawn pieces are the answer',
            (tester) async {
          await pump(tester, id, lang: lang, taskCount: 1);
          final pieces = drawn(tester);
          final total = pieces.fold(0, (sum, p) => sum + p);
          expect(total, task(tester).a);

          await tester.pump(const Duration(seconds: 1));
          expect(drawn(tester), pieces, reason: 'nothing moves');

          final t = task(tester);
          await answer(tester, t.expected, t.expectedSecond);
          final session = (await db.select(db.sessions).get()).single;
          expect(session.wrongAttempts, 0);
          expect(session.completed, isTrue);
        });
      }
    }
  });

  testWidgets('the English pad has a quarter, no 2 and no 20 cents',
      (tester) async {
    await pump(tester, 'money_compose', lang: 'en', taskCount: 1);
    final keys = [
      for (final face
          in tester.widgetList<MoneyKeyFace>(find.byType(MoneyKeyFace)))
        face.cents,
    ];
    expect(keys, [5, 10, 25, 100, 500, 1000, 2000]);
    expect(find.bySemanticsLabel('25¢'), findsOneWidget);

    var rest = task(tester).expected;
    for (var i = keys.length - 1; i >= 0; i--) {
      while (rest >= keys[i]) {
        rest -= keys[i];
        await tap(tester, 'choice-$i');
      }
    }
    expect(rest, 0);
    await tap(tester, 'submit');
    await tester.pumpAndSettle();
    expect((await db.select(db.sessions).get()).single.wrongAttempts, 0);
  });

  testWidgets('a big pile shrinks instead of overflowing', (tester) async {
    await pump(tester, 'money_compose');
    for (var i = 0; i < 60; i++) {
      await tap(tester, 'choice-${i % 9}');
    }
    expect(display(tester).pieces, hasLength(60));
    expect(tester.takeException(), isNull);
  });

  for (final lang in ['de', 'en']) {
    testWidgets('change in $lang shows the price tag and the money',
        (tester) async {
      await pump(tester, 'money_change', lang: lang, taskCount: 1);
      expect(find.byType(TillPicture), findsOneWidget);
      final t = task(tester);
      expect(drawn(tester), [t.a]);
      await answer(tester, t.expected, t.expectedSecond);
      expect((await db.select(db.sessions).get()).single.wrongAttempts, 0);
    });

    for (final id in ['money_shopping', 'money_price_list']) {
      testWidgets('$id in $lang: two lists and the total', (tester) async {
        await pump(tester, id, lang: lang, taskCount: 1);
        final t = task(tester);
        expect(find.byType(ShoppingCards), findsOneWidget);
        for (final line in t.purchases) {
          expect(find.text('${line.quantity} × ${line.item.emoji}'),
              findsOneWidget);
        }
        await answer(tester, t.expected, t.expectedSecond);
        expect((await db.select(db.sessions).get()).single.wrongAttempts, 0);
      });
    }
  }

  testWidgets('a single digit of cents means tens of cents in dollars',
      (tester) async {
    await pump(tester, 'money_fill', lang: 'en', taskCount: 1);
    final t = task(tester);
    final cents = t.expectedSecond!;
    await answer(
        tester, t.expected, cents % 10 == 0 ? cents ~/ 10 : cents);
    expect((await db.select(db.sessions).get()).single.wrongAttempts, 0);
  });

  testWidgets('an amount with no such piece is written instead',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale('en'),
      home: Scaffold(body: TillPicture(price: 120, paid: 200)),
    ));
    await tester.pumpAndSettle();
    expect(find.text(r'$2.00'), findsOneWidget);
    expect(find.byType(MoneyPiece), findsNothing);
  });
}
