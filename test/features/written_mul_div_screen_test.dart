import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mathe_trainer/data/db/app_database.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/features/practice/practice_screen.dart';
import 'package:mathe_trainer/features/practice/widgets/help_card.dart';
import 'package:mathe_trainer/features/practice/widgets/task_display.dart';
import 'package:mathe_trainer/l10n/l10n.dart';
import 'package:mathe_trainer/providers.dart';
import 'package:mathe_trainer/theme/app_theme.dart';

import '../support/l10n.dart';
import '../support/real_font.dart';

/// Written multiplication and division on the real practice screen, on the
/// small tablet and below.
void main() {
  setUpAll(loadRealFont);

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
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

  TaskDisplay display(WidgetTester tester) =>
      tester.widget<TaskDisplay>(find.byType(TaskDisplay));

  Future<Task> open(
    WidgetTester tester,
    String lessonId, {
    Size size = const Size(960, 600),
    Locale locale = testLocale,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: locale,
          supportedLocales: [locale],
          theme: buildAppTheme(),
          home: PracticeScreen(
            key: ValueKey('$lessonId $size $locale'),
            lesson: lessonById(lessonId),
            taskCount: 5,
            seed: 4,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return display(tester).task;
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pump();
  }

  Future<void> type(WidgetTester tester, String digits) async {
    for (final digit in digits.split('')) {
      await tap(tester, 'digit-$digit');
    }
  }

  String note(WidgetTester tester, int slot) => tester
      .widget<Text>(find.descendant(
          of: find.byKey(Key('carry-$slot')), matching: find.byType(Text)))
      .data!;

  testWidgets('German writes a multiplication on one line', (tester) async {
    final task = await open(tester, 'written_mul_one');
    expect(find.byKey(const Key('times-line')), findsOneWidget);
    expect(find.byKey(const Key('times-factor')), findsNothing);
    // Four boxes for a three-digit number, and a slot over all but the ones.
    expect(find.byKey(const Key('column-3')), findsOneWidget);
    expect(find.byKey(const Key('column-4')), findsNothing);
    expect(find.byKey(const Key('carry-0')), findsNothing);
    expect(find.byKey(const Key('carry-3')), findsOneWidget);
    // The ones of the result stand under the factor.
    final factor = find.descendant(
        of: find.byKey(const Key('times-line')),
        matching: find.text('${task.b}'));
    expect(
      tester.getCenter(find.byKey(const Key('column-0'))).dx,
      closeTo(tester.getCenter(factor.last).dx, 1),
    );
  });

  for (final language in ['en', 'fr', 'es', 'it']) {
    testWidgets('$language puts the factor under the number', (tester) async {
      final task =
          await open(tester, 'written_mul_one', locale: Locale(language));
      expect(find.byKey(const Key('times-factor')), findsOneWidget);
      expect(find.byKey(const Key('times-line')), findsNothing);
      final factor = find.descendant(
          of: find.byKey(const Key('times-factor')),
          matching: find.text('${task.b}'));
      expect(
        tester.getCenter(find.byKey(const Key('column-0'))).dx,
        closeTo(tester.getCenter(factor).dx, 1),
      );
    });
  }

  testWidgets('a selected slot takes the next digit', (tester) async {
    final task = await open(tester, 'written_mul_more');
    await tap(tester, 'carry-1');
    expect(display(tester).selectedNote, 1);
    expect(
        tester.getSemantics(find.byKey(const Key('carry-1'))).label,
        contains('Merkzahl'));
    await type(tester, '2');
    expect(note(tester, 1), '2');
    expect(display(tester).selectedNote, isNull);
    expect(display(tester).input, '');
    final answer = '${task.expected}';
    await type(tester, answer.split('').reversed.join());
    expect(display(tester).input, answer);
    await tap(tester, 'submit');
    await tester.pump(const Duration(milliseconds: 500));
    expect(display(tester).task, isNot(task));
    expect(note(tester, 1), '');
  });

  testWidgets('division with remainder: quotient, then rest', (tester) async {
    final task = await open(tester, 'written_div_rest');
    expect(find.byKey(const Key('rest')), findsOneWidget);
    expect(find.byKey(const Key('carry-0')), findsOneWidget);
    expect(find.byKey(const Key('carry-2')), findsNothing);
    await tap(tester, 'carry-0');
    await type(tester, '1');
    expect(note(tester, 0), '1');
    await type(tester, '${task.expected}');
    await tap(tester, 'submit');
    expect(display(tester).secondInput, '');
    await type(tester, '${task.expectedSecond}');
    await tap(tester, 'submit');
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 500));
    expect(display(tester).task, isNot(task));
  });

  testWidgets('no rest box where nothing is left', (tester) async {
    await open(tester, 'written_div_carry');
    expect(find.byKey(const Key('rest')), findsNothing);
    expect(find.byKey(const Key('quotient')), findsOneWidget);
  });

  const lessons = [
    'written_mul_more',
    'written_mul_big',
    'written_div_carry',
    'written_div_rest',
    'written_div_big',
  ];
  for (final size in const [Size(960, 600), Size(820, 420)]) {
    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets(
          'slots stay tappable under tip and solution, '
          '${size.width.toInt()}x${size.height.toInt()} '
          '${locale.languageCode}', (tester) async {
        for (final lesson in lessons) {
          final task =
              await open(tester, lesson, size: size, locale: locale);
          final keypad = tester.getRect(find.byKey(const Key('submit')));
          for (var miss = 1; miss <= 3; miss++) {
            await type(tester, '1');
            await tap(tester, 'submit');
            if (task.expectedSecond != null) {
              await type(tester, '1');
              await tap(tester, 'submit');
            }
            await tester.pump(const Duration(milliseconds: 400));
            final reason = '$lesson after $miss';
            expect(tester.takeException(), isNull, reason: reason);
            expect(find.byType(HelpCard),
                miss >= 2 ? findsOneWidget : findsNothing,
                reason: reason);
            final area = tester.getRect(find.byType(TaskDisplay));
            for (final slot in task.noteSlots) {
              final rect =
                  tester.getRect(find.byKey(Key('carry-$slot')));
              expect(rect.width, greaterThanOrEqualTo(48), reason: reason);
              expect(rect.height, greaterThanOrEqualTo(48), reason: reason);
              expect(area.inflate(1).contains(rect.center), isTrue,
                  reason: reason);
              // Reachable: nothing lies over it.
              await tester.tap(find.byKey(Key('carry-$slot')));
              await tester.pump();
              expect(display(tester).selectedNote, slot, reason: reason);
              await tap(tester, 'carry-$slot');
            }
            expect(tester.getRect(find.byKey(const Key('submit'))), keypad,
                reason: reason);
          }
        }
      });
    }
  }
}
