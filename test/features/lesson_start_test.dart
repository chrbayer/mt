import '../support/l10n.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/data/db/app_database.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/features/leaderboard/leaderboard_screen.dart';
import 'package:mathe_trainer/features/lessons/lesson_home_screen.dart';
import 'package:mathe_trainer/features/common/star_row.dart';
import 'package:mathe_trainer/features/practice/practice_screen.dart';
import 'package:mathe_trainer/features/practice/widgets/task_display.dart';
import 'package:mathe_trainer/providers.dart';
import 'package:mathe_trainer/theme/app_theme.dart';
import 'package:mathe_trainer/l10n/lesson_texts.dart';

import '../support/open_area.dart';

/// The path from the lesson tile through the start sheet into a run. This was
/// broken once: the sheet looked up its Navigator *after* popping itself, so
/// both buttons did nothing at all.
void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    final users = container.read(userRepositoryProvider);
    final id = await users.createUser(name: 'Mia', avatar: '🦊', colorIndex: 0);
    container.read(activeUserProvider.notifier).select((await users.findUser(id))!);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1.0;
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
    await tester.pumpAndSettle();
  }

  /// Opens the area of [group] and scrolls to [text] among its lessons.
  Future<Finder> lessonInArea(
      WidgetTester tester, LessonGroup group, String text) async {
    await openArea(tester, group);
    final target = find.text(text);
    await scrollTo(tester, target, scrollKey: 'area');
    return target.first;
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(await lessonInArea(
        tester, LessonGroup.upTo20, 'Plus mit Zehnerübergang'));
    await tester.pumpAndSettle();
    expect(find.text('Wie viele Aufgaben?'), findsOneWidget);
  }

  /// The title of an area card on the start screen.
  Finder cardTitle(LessonGroup group, String text) =>
      find.descendant(of: areaCard(group), matching: find.text(text));

  testWidgets('the explanation is hidden until the help icon is tapped',
      (tester) async {
    await pumpHome(tester);
    await openSheet(tester);

    const explanation = 'Die Einer ergeben zusammen 10 oder mehr - '
        'ein Zehner wandert weiter.';
    expect(find.text(explanation), findsNothing);

    await tester.tap(find.byTooltip('Was heißt das?'));
    await tester.pumpAndSettle();
    expect(find.text(explanation), findsOneWidget);

    await tester.tap(find.byTooltip('Was heißt das?'));
    await tester.pumpAndSettle();
    expect(find.text(explanation), findsNothing);
  });

  testWidgets("\"Los geht's\" actually starts the run", (tester) async {
    await pumpHome(tester);
    await openSheet(tester);

    await tester.tap(find.text("Los geht's"));
    await tester.pumpAndSettle();

    expect(find.byType(PracticeScreen), findsOneWidget);
    expect(find.byType(TaskDisplay), findsOneWidget);
  });

  testWidgets('the chosen task count is used and remembered', (tester) async {
    await pumpHome(tester);
    await openSheet(tester);

    await tester.tap(find.text('30'));
    await tester.pump();
    await tester.tap(find.text("Los geht's"));
    await tester.pumpAndSettle();

    expect(
      tester.widget<PracticeScreen>(find.byType(PracticeScreen)).taskCount,
      30,
    );
    // Remembered for this lesson, not as everyone's default.
    final prefs = await db.select(db.lessonPreferences).get();
    expect(prefs.single.lessonId, 'add_20_carry');
    expect(prefs.single.taskCount, 30);
    expect((await container.read(settingsRepositoryProvider).load())
        .defaultTaskCount, 10);
  });

  testWidgets('"Bestenliste" actually opens the leaderboard', (tester) async {
    await pumpHome(tester);
    await openSheet(tester);

    await tester.tap(find.text('Bestenliste'));
    await tester.pumpAndSettle();

    expect(find.byType(LeaderboardScreen), findsOneWidget);
  });

  testWidgets('all four number ranges are offered, smallest first',
      (tester) async {
    await pumpHome(tester);

    const titles = {
      LessonGroup.firstSteps: 'Erste Schritte',
      LessonGroup.upTo10: 'Bis 10',
      LessonGroup.upTo20: 'Bis 20',
      LessonGroup.upTo100: 'Bis 100',
      LessonGroup.upTo1000: 'Bis 1000',
      LessonGroup.timesTables: 'Einmaleins',
      LessonGroup.timesAndDivision: 'Mal und Geteilt',
      LessonGroup.everyday: 'Uhrzeit und Zeitspannen',
      LessonGroup.money: 'Geld',
    };
    for (final entry in titles.entries) {
      expect(cardTitle(entry.key, entry.value), findsOneWidget,
          reason: entry.value);
    }
    // Smallest first, reading the grid line by line.
    var last = const Offset(-1, -1);
    for (final group in titles.keys) {
      final at = tester.getTopLeft(areaCard(group));
      expect(at.dy > last.dy || (at.dy == last.dy && at.dx > last.dx), isTrue,
          reason: '$group');
      last = at;
    }
  });

  testWidgets('a switched-off group is not offered to that child',
      (tester) async {
    final users = container.read(userRepositoryProvider);
    final id = container.read(activeUserProvider)!.id;
    await users.setHiddenGroups(id, {
      LessonGroup.upTo100,
      LessonGroup.upTo1000,
      LessonGroup.timesTables,
      LessonGroup.timesAndDivision,
    });
    container.read(activeUserProvider.notifier).select((await users.findUser(id))!);

    await pumpHome(tester);

    expect(
        cardTitle(LessonGroup.firstSteps, 'Erste Schritte'), findsOneWidget);
    expect(cardTitle(LessonGroup.upTo10, 'Bis 10'), findsOneWidget);
    // Scrolling to the bottom must not turn up the hidden ones.
    for (var i = 0; i < 6; i++) {
      await tester.drag(
          find.byKey(const Key('catalogue')), const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    expect(find.text('Bis 100'), findsNothing);
    expect(areaCard(LessonGroup.upTo100), findsNothing);
    // The backwards tables are still on, and now stand on their own.
    expect(areaCard(LessonGroup.timesTables), findsNothing);
    expect(cardTitle(LessonGroup.reverseTimesTables, 'Einmaleins rückwärts'),
        findsOneWidget);
    expect(find.text('Einmaleins'), findsNothing);
  });

  testWidgets('a child with no group at all is told what is wrong',
      (tester) async {
    final users = container.read(userRepositoryProvider);
    final id = container.read(activeUserProvider)!.id;
    await users.setHiddenGroups(id, LessonGroup.values.toSet());
    container.read(activeUserProvider.notifier).select((await users.findUser(id))!);

    await pumpHome(tester);

    expect(find.textContaining('kein Bereich freigeschaltet'), findsOneWidget);
    expect(find.byKey(const Key('catalogue')), findsNothing);
  });

  testWidgets('every tile wears its stars, empty ones included',
      (tester) async {
    await pumpHome(tester);
    await lessonInArea(tester, LessonGroup.firstSteps, 'Wie viele? (Reihe)');

    // Nothing practised yet: every tile shows three outlines, which is what
    // says "still open" without a word. Scoped to StarRow, because the total
    // badge carries a star of its own.
    expect(
      find.descendant(
        of: find.byType(StarRow),
        matching: find.byIcon(Icons.star_rounded),
      ),
      findsNothing,
    );
    expect(find.byIcon(Icons.star_outline_rounded), findsWidgets);
    expect(find.text('noch nicht geübt'), findsWidgets);
    // The area's own total.
    expect(find.textContaining('0 von '), findsOneWidget);
  });

  testWidgets('the total counts a lesson once, however often it is played',
      (tester) async {
    final user = container.read(activeUserProvider)!;
    final sessions = container.read(sessionRepositoryProvider);

    Future<void> run(String lessonId, int wrong) async {
      final id = await sessions.startSession(
        userId: user.id,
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
              task: const Task(
                  a: 4, b: 3, op: Operation.add, form: TaskForm.result),
              elapsedMs: 3000,
              wrongAttempts: i < wrong ? 1 : 0,
            ),
        ],
      );
    }

    // Three clean runs of one lesson are still three stars.
    await run('partners_of_ten', 0);
    await run('partners_of_ten', 0);
    await run('partners_of_ten', 0);
    await pumpHome(tester);
    // The total in the app bar, and the same three on the area's card.
    final total = find.descendant(
        of: find.byType(AppBar), matching: find.textContaining('3 von '));
    expect(total, findsOneWidget);

    // A second lesson, two stars: 20 % wrong.
    await run('add_10', 2);
    await pumpHome(tester);
    expect(
        find.descendant(
            of: find.byType(AppBar), matching: find.textContaining('5 von ')),
        findsOneWidget);

    // Both lessons live in "Bis 10".
    await lessonInArea(tester, LessonGroup.upTo10, 'Verliebte Zahlen');
    expect(
      find.descendant(
        of: find.byType(StarRow),
        matching: find.byIcon(Icons.star_rounded),
      ),
      findsNWidgets(5),
    );
  });

  group('the daily cap on scored runs', () {
    /// The lesson [openSheet] opens - taken from the catalogue rather than
    /// written down, because the title is what the tap actually finds.
    final sheetLesson = lessonCatalog
        .firstWhere((l) => lessonTitle(deL10n, l) == 'Plus mit Zehnerübergang')
        .id;

    /// One completed run of the lesson the start sheet opens.
    Future<void> countedRun() async {
      final user = container.read(activeUserProvider)!;
      final sessions = container.read(sessionRepositoryProvider);
      final now = DateTime.now();
      final id = await sessions.startSession(
        userId: user.id,
        lessonId: sheetLesson,
        taskCount: 10,
        seed: 1,
      );
      await sessions.finishSession(
        sessionId: id,
        completed: true,
        scoredRunLimit: 3,
        dayStartMs:
            DateTime(now.year, now.month, now.day).millisecondsSinceEpoch,
        results: [
          for (var i = 0; i < 10; i++)
            const TaskResult(
              task:
                  Task(a: 47, b: 38, op: Operation.add, form: TaskForm.result),
              elapsedMs: 3000,
              wrongAttempts: 0,
            ),
        ],
      );
    }

    testWidgets('says nothing while there are runs left', (tester) async {
      await countedRun();
      await countedRun();
      await pumpHome(tester);
      await openSheet(tester);

      expect(find.textContaining('gewertet'), findsNothing);
      // The slot still carries what three bolts take.
      expect(find.textContaining('pro Aufgabe'), findsOneWidget);
    });

    testWidgets('and says so once the lesson has counted three times',
        (tester) async {
      // A rule that quietly stops counting is exactly what must be said.
      for (var i = 0; i < 3; i++) {
        await countedRun();
      }
      await pumpHome(tester);
      await openSheet(tester);

      expect(find.textContaining('Heute schon 3× gewertet'), findsOneWidget);
      // It takes the slot rather than adding a line - the sheet must not grow.
      expect(find.textContaining('pro Aufgabe'), findsNothing);
      // Practising is still allowed; only the counting stopped.
      final start = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text("Los geht's"),
          matching: find.byType(FilledButton),
        ),
      );
      expect(start.onPressed, isNotNull);
    });
  });

  testWidgets('the very first lesson is the gentlest one', (tester) async {
    await pumpHome(tester);
    await openArea(tester, LessonGroup.firstSteps);

    final first = tester.getRect(find.text('Wie viele? (Reihe)'));
    expect(first.top, lessThan(300));
    expect(first.left, lessThan(400));
  });
}
