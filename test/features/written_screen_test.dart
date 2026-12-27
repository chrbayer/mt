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
import 'package:mathe_trainer/providers.dart';
import 'package:mathe_trainer/theme/app_theme.dart';

import '../support/l10n.dart';
import '../support/real_font.dart';

/// Written arithmetic on the real practice screen, on the smallest tablet.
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

  Future<Task> open(WidgetTester tester, String lessonId) async {
    tester.view.physicalSize = const Size(960, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: testLocalizationsDelegates,
          locale: testLocale,
          supportedLocales: testSupportedLocales,
          theme: buildAppTheme(),
          home: PracticeScreen(
              lesson: lessonById(lessonId), taskCount: 5, seed: 4),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return tester.widget<TaskDisplay>(find.byType(TaskDisplay)).task;
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pump();
  }

  String box(WidgetTester tester, int column) => tester
      .widget<Text>(find.descendant(
          of: find.byKey(Key('column-$column')), matching: find.byType(Text)))
      .data!;

  testWidgets('the digits go in from the ones leftwards', (tester) async {
    final task = await open(tester, 'written_add_one');
    final answer = '${task.expected}';
    for (var column = 0; column < answer.length; column++) {
      await tap(tester, 'digit-${answer[answer.length - 1 - column]}');
      expect(box(tester, column), answer[answer.length - 1 - column]);
      if (column + 1 < answer.length) expect(box(tester, column + 1), '');
    }
    await tap(tester, 'submit');
    final display = tester.widget<TaskDisplay>(find.byType(TaskDisplay));
    expect(display.input, answer);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<TaskDisplay>(find.byType(TaskDisplay)).task,
        isNot(task));
  });

  testWidgets('typing 3, 2, 6 gives 623', (tester) async {
    await open(tester, 'written_add_two');
    for (final digit in [3, 2, 6]) {
      await tap(tester, 'digit-$digit');
    }
    expect(tester.widget<TaskDisplay>(find.byType(TaskDisplay)).input, '623');
  });

  testWidgets('a tap on a slot notes a number and clears it again',
      (tester) async {
    await open(tester, 'written_add_three');
    Finder note(String text) => find.descendant(
        of: find.byKey(const Key('carry-1')), matching: find.text(text));
    expect(note(''), findsOneWidget);
    // One slot for every column but the ones.
    expect(find.byKey(const Key('carry-0')), findsNothing);
    expect(find.byKey(const Key('carry-2')), findsOneWidget);
    expect(
        tester.getSemantics(find.byKey(const Key('carry-1'))).label,
        contains('Merkzahl'));
    for (final expected in ['1', '2', '']) {
      await tap(tester, 'carry-1');
      expect(note(expected), findsOneWidget);
    }
  });

  testWidgets('the keypad stays put when the help appears', (tester) async {
    final task = await open(tester, 'written_sub_10000');
    final keypad = tester.getRect(find.byKey(const Key('submit')));
    await tap(tester, 'carry-2');
    for (var i = 0; i < 2; i++) {
      await tap(tester, 'digit-1');
      await tap(tester, 'submit');
    }
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(HelpCard), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byKey(const Key('submit'))), keypad);
    expect(tester.widget<TaskDisplay>(find.byType(TaskDisplay)).notes[2], 1);
    expect(find.textContaining(deL10n.hintColumnByColumn), findsOneWidget);
    expect(find.textContaining('${task.expected}'), findsNothing);
  });
}
