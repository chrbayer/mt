import '../support/l10n.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/data/db/app_database.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/lesson_filter.dart';
import 'package:mathe_trainer/domain/practice_limit.dart';
import 'package:mathe_trainer/data/repositories/user_repository.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/features/common/star_row.dart';
import 'package:mathe_trainer/features/lessons/lesson_home_screen.dart';
import 'package:mathe_trainer/providers.dart';
import 'package:mathe_trainer/theme/app_theme.dart';
import 'package:mathe_trainer/l10n/lesson_texts.dart';
import 'package:mathe_trainer/l10n/choice_texts.dart';

/// Hiding what is done turns a catalogue of seventy-five into a to-do list.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late User mia;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    final users = container.read(userRepositoryProvider);
    final id = await users.createUser(name: 'Mia', avatar: '🦊', colorIndex: 0);
    mia = (await users.findUser(id))!;
    container.read(activeUserProvider.notifier).select(mia);
    // This file is about the catalogue, not about time: the fabricated
    // practice below runs into the default caps otherwise.
    await container.read(settingsRepositoryProvider).setPracticeLimits(
          const PracticeLimits(
            stretchMinutes: 0,
            breakMinutes: 15,
            dailyMinutes: 0,
          ),
        );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// A clean run of [lessonId] at [msPerTask] - fast enough for three bolts
  /// when it is well under the lesson's target.
  Future<void> run(String lessonId, {required int msPerTask}) async {
    final sessions = container.read(sessionRepositoryProvider);
    final id = await sessions.startSession(
      userId: mia.id,
      lessonId: lessonId,
      taskCount: 10,
      seed: 1,
    );
    await sessions.finishSession(
      sessionId: id,
      completed: true,
      results: [
        for (var i = 0; i < 10; i++)
          TaskResult(
            task: Task(a: 47, b: 38, op: Operation.add, form: TaskForm.result),
            elapsedMs: msPerTask,
            wrongAttempts: 0,
          ),
      ],
    );
  }

  Future<void> setFilter(LessonFilter filter) async {
    await container.read(userRepositoryProvider).setLessonFilter(mia.id, filter);
    container.read(activeUserProvider.notifier).select(
          (await container.read(userRepositoryProvider).findUser(mia.id))!,
        );
  }

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(2400, 1500);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(localizationsDelegates: testLocalizationsDelegates, locale: testLocale, supportedLocales: testSupportedLocales, 
          theme: buildAppTheme(),
          home: const LessonHomeScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Group headings are unique; lesson titles are not - "Plus mit
  /// Zehnerübergang" exists in three number ranges. So the screen is checked
  /// by what a whole group does, and the per-lesson rule by its own test.
  Future<bool> showsGroup(WidgetTester tester, LessonGroup group) async {
    // Back to the top first: the list keeps its offset across a re-pump, so
    // a second look would otherwise start below what it is searching for.
    await tester.drag(find.byKey(const Key('catalogue')), const Offset(0, 12000));
    await tester.pump();

    // Inside the list only: the jump chips carry the same names.
    final heading = find.descendant(
      of: find.byKey(const Key('catalogue')),
      matching: find.text(groupTitle(deL10n, group)),
    );
    for (var i = 0; i < 30; i++) {
      if (heading.evaluate().isNotEmpty) return true;
      await tester.drag(find.byKey(const Key('catalogue')), const Offset(0, -400));
      await tester.pump();
    }
    return heading.evaluate().isNotEmpty;
  }

  /// Every lesson of "Uhrzeit und Geld", done at the given pace.
  Future<void> finishEveryday({required int msPerTask}) async {
    for (final lesson in lessonsInGroup(LessonGroup.everyday)) {
      await run(lesson.id, msPerTask: msPerTask);
    }
  }

  testWidgets('nothing is hidden until the filter is set', (tester) async {
    await finishEveryday(msPerTask: 1000);
    await pump(tester);

    expect(await showsGroup(tester, LessonGroup.everyday), isTrue);
  });

  testWidgets('three stars are enough to drop out of the list',
      (tester) async {
    // Clean but slow: three stars, no bolts.
    await finishEveryday(msPerTask: 60000);
    await setFilter(LessonFilter.mastered);
    await pump(tester);

    expect(await showsGroup(tester, LessonGroup.everyday), isFalse);
  });

  testWidgets('the finer setting keeps what is right but still slow',
      (tester) async {
    await finishEveryday(msPerTask: 60000);
    await setFilter(LessonFilter.perfected);
    await pump(tester);

    expect(await showsGroup(tester, LessonGroup.everyday), isTrue,
        reason: 'three stars, but no bolts - there is still something to do');
  });

  testWidgets('and drops it once it is quick as well', (tester) async {
    await finishEveryday(msPerTask: 1000);
    await setFilter(LessonFilter.perfected);
    await pump(tester);

    expect(await showsGroup(tester, LessonGroup.everyday), isFalse);
  });

  testWidgets('an untouched group always stays', (tester) async {
    await setFilter(LessonFilter.mastered);
    await pump(tester);

    expect(await showsGroup(tester, LessonGroup.upTo1000), isTrue);
  });

  /// Works through every lesson of the first steps once.
  Future<void> finishFirstSteps({required int wrongPerTask}) async {
    for (final lesson in lessonsInGroup(LessonGroup.firstSteps)) {
      final sessions = container.read(sessionRepositoryProvider);
      final id = await sessions.startSession(
        userId: mia.id,
        lessonId: lesson.id,
        taskCount: 10,
        seed: 1,
      );
      await sessions.finishSession(
        sessionId: id,
        completed: true,
        results: [
          for (var i = 0; i < 10; i++)
            TaskResult(
              task:
                  Task(a: 3, b: 1, op: Operation.add, form: TaskForm.quantity),
              elapsedMs: 1000,
              wrongAttempts: wrongPerTask,
            ),
        ],
      );
    }
  }

  testWidgets('the first steps are filtered away like everything else',
      (tester) async {
    await finishFirstSteps(wrongPerTask: 0);
    await setFilter(LessonFilter.mastered);
    await pump(tester);

    expect(await showsGroup(tester, LessonGroup.firstSteps), isFalse);

    // The stricter setting keeps them: there are no bolts to earn where
    // nothing is timed.
    await setFilter(LessonFilter.perfected);
    await pump(tester);
    expect(await showsGroup(tester, LessonGroup.firstSteps), isTrue);
  });

  testWidgets('a sloppy pass through the first steps does not clear them',
      (tester) async {
    // This is what used to happen: full marks for finishing, so one pass
    // emptied the group however it had gone. Now the stars follow the error
    // rate there too, and a pass full of mistakes leaves the group standing.
    await finishFirstSteps(wrongPerTask: 1);
    await setFilter(LessonFilter.mastered);
    await pump(tester);

    expect(await showsGroup(tester, LessonGroup.firstSteps), isTrue);
  });

  testWidgets('the filter can be changed from the catalogue itself',
      (tester) async {
    await finishEveryday(msPerTask: 60000);
    await pump(tester);

    await tester.tap(find.byIcon(Icons.filter_list_off));
    await tester.pumpAndSettle();
    await tester.tap(find.text(lessonFilterTitle(deL10n, LessonFilter.mastered)));
    await tester.pumpAndSettle();

    expect(
      (await container.read(userRepositoryProvider).findUser(mia.id))!.filter,
      LessonFilter.mastered,
    );
    expect(await showsGroup(tester, LessonGroup.everyday), isFalse);
  });

  testWidgets('with everything hidden the screen says so', (tester) async {
    // One group left, and every lesson of it filtered away.
    await container.read(userRepositoryProvider).setHiddenGroups(
          mia.id,
          LessonGroup.values.where((g) => g != LessonGroup.everyday).toSet(),
        );
    await finishEveryday(msPerTask: 1000);
    await setFilter(LessonFilter.mastered);
    await pump(tester);

    expect(find.text('Alles geschafft!'), findsOneWidget);
  });

  group('the totals in the status line', () {
    /// Reads the two badges off the app bar: stars first, then bolts.
    List<String> badges(WidgetTester tester) => [
          for (final total in tester.widgetList<StarTotal>(
              find.byType(StarTotal)))
            total.possible == null
                ? '${total.earned}'
                : '${total.earned} von ${total.possible}',
        ];

    testWidgets('the filter does not touch them', (tester) async {
      await finishEveryday(msPerTask: 1000);
      await pump(tester);
      final before = badges(tester);

      // Hiding what is done tidies the list; it does not hand the stars
      // back, and the maximum is unchanged either way.
      await setFilter(LessonFilter.mastered);
      await pump(tester);

      expect(badges(tester), before);
      expect(await showsGroup(tester, LessonGroup.everyday), isFalse,
          reason: 'the group really is filtered away');
    });

    testWidgets('only locking a group changes what there is to collect',
        (tester) async {
      await pump(tester);
      final withEverything = badges(tester).first;

      await container.read(userRepositoryProvider).setHiddenGroups(
            mia.id,
            {LessonGroup.upTo1000},
          );
      container.read(activeUserProvider.notifier).select(
            (await container.read(userRepositoryProvider).findUser(mia.id))!,
          );
      await pump(tester);

      expect(badges(tester).first, isNot(withEverything));
    });

    testWidgets('the bolts are counted, the stars also carry the maximum',
        (tester) async {
      // Clean and quick: three stars and three bolts for one lesson.
      await run('add_100_carry', msPerTask: 3000);
      await pump(tester);

      final shown = badges(tester);
      expect(shown, hasLength(2));
      expect(shown.first, contains(' von '));
      expect(shown.last, '3', reason: 'bolts show a count, not a maximum');
    });
  });
}
