import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mathe_trainer/data/db/app_database.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/lesson_filter.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/features/lessons/lesson_home_screen.dart';
import 'package:mathe_trainer/l10n/lesson_texts.dart';
import 'package:mathe_trainer/providers.dart';
import 'package:mathe_trainer/theme/app_theme.dart';

import '../support/l10n.dart';
import '../support/layout_screens.dart';
import '../support/real_font.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late User mia;

  setUpAll(loadRealFont);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    mia = await seedLayoutData(container);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = const Size(960, 600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final users = container.read(userRepositoryProvider);
    container
        .read(activeUserProvider.notifier)
        .select((await users.findUser(mia.id))!);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: testLocalizationsDelegates,
          locale: testLocale,
          supportedLocales: testSupportedLocales,
          theme: buildAppTheme(),
          home: const LessonHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder chip(LessonGroup group) => find.byKey(Key('jump-${group.name}'));

  Finder heading(LessonGroup group) => find.descendant(
        of: find.byKey(const Key('catalogue')),
        matching: find.text(groupTitle(deL10n, group)),
      );

  Future<void> jumpTo(WidgetTester tester, LessonGroup group) async {
    await tester.ensureVisible(chip(group));
    await tester.pumpAndSettle();
    await tester.tap(chip(group));
    await tester.pumpAndSettle();
  }

  Future<void> show(Set<LessonGroup> groups) =>
      container.read(userRepositoryProvider).setHiddenGroups(
          mia.id, LessonGroup.values.toSet().difference(groups));

  testWidgets('a first tap on the last chip lands on the last group',
      (tester) async {
    await pumpHome(tester);
    final last = LessonGroup.values.last;
    expect(tester.getRect(heading(last)).top, greaterThan(600));

    await jumpTo(tester, last);

    final viewport = tester.getRect(find.byKey(const Key('catalogue')));
    final box = tester.getRect(heading(last));
    expect(box.top, greaterThanOrEqualTo(viewport.top));
    expect(box.bottom, lessThanOrEqualTo(viewport.bottom));
  });

  testWidgets('a group in the middle ends up at the very top', (tester) async {
    await pumpHome(tester);

    await jumpTo(tester, LessonGroup.upTo100);

    final viewport = tester.getRect(find.byKey(const Key('catalogue')));
    expect(tester.getRect(heading(LessonGroup.upTo100)).top,
        closeTo(viewport.top, 2));
  });

  testWidgets('the bar is small and its chips are big enough', (tester) async {
    await pumpHome(tester);

    expect(tester.getSize(chip(LessonGroup.firstSteps)).height, 48);
    final bar = tester.getRect(find.byKey(const Key('catalogue'))).top -
        tester.getRect(find.byType(AppBar)).bottom;
    expect(bar, lessThanOrEqualTo(56));
  });

  testWidgets('with two groups there is no bar', (tester) async {
    await show({LessonGroup.upTo10, LessonGroup.upTo20});
    await pumpHome(tester);

    expect(chip(LessonGroup.upTo10), findsNothing);
    expect(chip(LessonGroup.upTo20), findsNothing);
  });

  testWidgets('a group the filter has emptied has no chip', (tester) async {
    await show({
      LessonGroup.upTo20,
      LessonGroup.upTo100,
      LessonGroup.upTo1000,
      LessonGroup.everyday,
    });
    final sessions = container.read(sessionRepositoryProvider);
    for (final lesson in lessonsInGroup(LessonGroup.everyday)) {
      final id = await sessions.startSession(
          userId: mia.id, lessonId: lesson.id, taskCount: 10, seed: 1);
      await sessions.finishSession(
        sessionId: id,
        completed: true,
        results: [
          for (var i = 0; i < 10; i++)
            TaskResult(
              task: Task(
                  a: 40 + i, b: 30, op: Operation.add, form: TaskForm.result),
              elapsedMs: 1000,
              wrongAttempts: 0,
            ),
        ],
      );
    }
    await container
        .read(userRepositoryProvider)
        .setLessonFilter(mia.id, LessonFilter.mastered);
    // The generous width: this is about the chips, not about the app bar.
    await pumpHome(tester, size: const Size(1280, 800));

    expect(chip(LessonGroup.upTo100), findsOneWidget);
    expect(chip(LessonGroup.everyday), findsNothing);
  });
}
