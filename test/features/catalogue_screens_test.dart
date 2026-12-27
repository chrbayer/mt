import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mathe_trainer/data/db/app_database.dart';
import 'package:mathe_trainer/domain/assignment.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/lesson_filter.dart';
import 'package:mathe_trainer/domain/practice_limit.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/features/common/star_row.dart';
import 'package:mathe_trainer/features/lessons/area_screen.dart';
import 'package:mathe_trainer/features/lessons/lesson_home_screen.dart';
import 'package:mathe_trainer/features/lessons/lesson_tile.dart';
import 'package:mathe_trainer/features/lessons/start_lesson_sheet.dart';
import 'package:mathe_trainer/features/practice/practice_screen.dart';
import 'package:mathe_trainer/features/practice/widgets/task_display.dart';
import 'package:mathe_trainer/l10n/choice_texts.dart';
import 'package:mathe_trainer/l10n/l10n.dart';
import 'package:mathe_trainer/l10n/lesson_texts.dart';
import 'package:mathe_trainer/providers.dart';
import 'package:mathe_trainer/theme/app_theme.dart';

import '../support/l10n.dart';
import '../support/open_area.dart';
import '../support/real_font.dart';

/// The start screen with its area cards, "Zuletzt geübt" and the screen of
/// one area.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late User mia;
  late bool realFont;

  setUpAll(() async => realFont = await loadRealFont());

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    final users = container.read(userRepositoryProvider);
    final id = await users.createUser(name: 'Mia', avatar: '🦊', colorIndex: 0);
    mia = (await users.findUser(id))!;
    container.read(activeUserProvider.notifier).select(mia);
    await container.read(settingsRepositoryProvider).setPracticeLimits(
        const PracticeLimits(
            stretchMinutes: 0, breakMinutes: 15, dailyMinutes: 0));
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// One finished run of ten tasks, [daysAgo] days ago.
  Future<void> practise(
    String lessonId, {
    int daysAgo = 1,
    int wrong = 0,
    int msPerTask = 3000,
  }) async {
    final sessions = container.read(sessionRepositoryProvider);
    final id = await sessions.startSession(
        userId: mia.id, lessonId: lessonId, taskCount: 10, seed: 1);
    await sessions.finishSession(
      sessionId: id,
      completed: true,
      results: [
        for (var i = 0; i < 10; i++)
          TaskResult(
            task: const Task(
                a: 4, b: 3, op: Operation.add, form: TaskForm.result),
            elapsedMs: msPerTask,
            wrongAttempts: i < wrong ? 1 : 0,
          ),
      ],
    );
    final at = DateTime.now().subtract(Duration(days: daysAgo));
    await (db.update(db.sessions)..where((s) => s.id.equals(id))).write(
      SessionsCompanion(
        startedAtMs: Value(at.millisecondsSinceEpoch - 30000),
        finishedAtMs: Value(at.millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> show(Set<LessonGroup> groups) async {
    final users = container.read(userRepositoryProvider);
    await users.setHiddenGroups(
        mia.id, LessonGroup.values.toSet().difference(groups));
    container
        .read(activeUserProvider.notifier)
        .select((await users.findUser(mia.id))!);
  }

  Future<void> setFilter(LessonFilter filter) async {
    final users = container.read(userRepositoryProvider);
    await users.setLessonFilter(mia.id, filter);
    container
        .read(activeUserProvider.notifier)
        .select((await users.findUser(mia.id))!);
  }

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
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
          localizationsDelegates: testLocalizationsDelegates,
          locale: locale,
          supportedLocales: [locale],
          theme: buildAppTheme(),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpHome(WidgetTester tester, {Size size = const Size(960, 600)}) =>
      pump(tester, const LessonHomeScreen(), size: size);

  List<String> recent(WidgetTester tester) => [
        for (final element in find
            .byWidgetPredicate((w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('recent-'))
            .evaluate())
          (element.widget.key! as ValueKey<String>).value.substring(7),
      ];

  StarTotal totalOn(WidgetTester tester, Finder scope) => tester.widget(
      find.descendant(of: scope, matching: find.byType(StarTotal)));

  group('the area cards', () {
    testWidgets('count the stars of all their lessons, filtered or not',
        (tester) async {
      await practise('add_10'); // three stars
      await practise('sub_10', wrong: 2); // two
      await pumpHome(tester);
      final possible = lessonsInGroup(LessonGroup.upTo10).length * 3;
      var total = totalOn(tester, areaCard(LessonGroup.upTo10));
      expect((total.earned, total.possible), (5, possible));

      await setFilter(LessonFilter.mastered);
      await pumpHome(tester);
      total = totalOn(tester, areaCard(LessonGroup.upTo10));
      expect((total.earned, total.possible), (5, possible));
    });

    testWidgets('one card for both directions of the times tables',
        (tester) async {
      await practise('times_2');
      await practise('div_by_2');
      await pumpHome(tester);

      expect(areaCard(LessonGroup.reverseTimesTables), findsNothing);
      final total = totalOn(tester, areaCard(LessonGroup.timesTables));
      expect((total.earned, total.possible), (6, 60));
    });

    testWidgets('a full one is marked and still opens', (tester) async {
      await show({LessonGroup.upTo10});
      for (final lesson in lessonsInGroup(LessonGroup.upTo10)) {
        await practise(lesson.id);
      }
      await pumpHome(tester);

      expect(
        find.descendant(
            of: areaCard(LessonGroup.upTo10),
            matching: find.byIcon(Icons.check_circle)),
        findsOneWidget,
      );
      await openArea(tester, LessonGroup.upTo10);
      expect(find.byType(LessonTile), findsWidgets);
    });

    testWidgets('a card is one button', (tester) async {
      final handle = tester.ensureSemantics();
      await show({LessonGroup.upTo10});
      await pumpHome(tester);

      final node = tester.getSemantics(areaCard(LessonGroup.upTo10));
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.label, contains('Bis 10'));
      expect(node.label, contains('0 von 18'));
      handle.dispose();
    });

    testWidgets('an area with everything filtered away has none',
        (tester) async {
      await show({LessonGroup.upTo10, LessonGroup.upTo20});
      for (final lesson in lessonsInGroup(LessonGroup.upTo10)) {
        await practise(lesson.id);
      }
      await setFilter(LessonFilter.mastered);
      await pumpHome(tester);

      expect(areaCard(LessonGroup.upTo10), findsNothing);
      expect(areaCard(LessonGroup.upTo20), findsOneWidget);
    });

    testWidgets('the last one opens the last group', (tester) async {
      await pumpHome(tester);
      await openArea(tester, LessonGroup.values.last);

      final tiles = tester.widgetList<LessonTile>(find.byType(LessonTile));
      expect(tiles.map((t) => t.lesson.id),
          lessonsInGroup(LessonGroup.values.last).map((l) => l.id));
    });

    testWidgets('are still in sight on 960x600 below suggestion and row',
        (tester) async {
      await practise('add_10');
      await practise('sub_10');
      await pumpHome(tester);

      expect(find.byIcon(Icons.lightbulb_outline), findsOneWidget);
      expect(find.text('Zuletzt geübt'), findsOneWidget);
      final card = tester.getRect(areaCard(LessonGroup.firstSteps));
      expect(600 - card.top, greaterThanOrEqualTo(60));
    });
  });

  group('"Zuletzt geübt"', () {
    testWidgets('is absent while nothing has been practised', (tester) async {
      await pumpHome(tester);

      expect(find.text('Zuletzt geübt'), findsNothing);
      expect(recent(tester), isEmpty);
    });

    testWidgets('newest first, as many as fit in one row', (tester) async {
      for (final (days, id) in [
        (5, 'add_10'),
        (1, 'sub_10'),
        (3, 'mix_10'),
        (2, 'add_20_plain'),
        (4, 'sub_20_plain'),
      ]) {
        await practise(id, daysAgo: days);
      }
      await pumpHome(tester);
      expect(recent(tester), ['sub_10', 'add_20_plain', 'mix_10']);

      await pumpHome(tester, size: const Size(1280, 800));
      expect(recent(tester),
          ['sub_10', 'add_20_plain', 'mix_10', 'sub_20_plain']);
    });

    testWidgets('leaves out what the filter hides and hidden groups',
        (tester) async {
      await practise('add_10'); // three stars
      await practise('sub_10', daysAgo: 2, wrong: 1);
      await practise('add_20_plain', daysAgo: 3, wrong: 1);
      await show({LessonGroup.upTo10});
      await setFilter(LessonFilter.mastered);
      await pumpHome(tester);

      expect(recent(tester), ['sub_10']);
    });

    testWidgets('leaves out what has a card above and what is suggested',
        (tester) async {
      // Shaky, so it is the suggestion.
      await practise('sub_10', wrong: 6);
      await practise('add_10', daysAgo: 2);
      await practise('mix_10', daysAgo: 3);
      await container.read(assignmentRepositoryProvider).createAssignment(
            userId: mia.id,
            lessonIds: const ['add_10'],
            rhythm: AssignmentRhythm.daily,
            runs: 1,
            taskCount: 10,
            minStars: 0,
            minBolts: 0,
          );
      await pumpHome(tester);

      expect(recent(tester), ['mix_10']);
    });

    testWidgets('keeps a lesson whose one-off assignment is long over',
        (tester) async {
      await practise('add_10', daysAgo: 1);
      await container.read(assignmentRepositoryProvider).createAssignment(
            userId: mia.id,
            lessonIds: const ['add_10'],
            rhythm: AssignmentRhythm.daily,
            repeats: false,
            onDayMs: DateTime.now()
                .subtract(const Duration(days: 9))
                .millisecondsSinceEpoch,
            runs: 1,
            taskCount: 10,
            minStars: 0,
            minBolts: 0,
          );
      await pumpHome(tester);

      expect(recent(tester), ['add_10']);
    });

    testWidgets('says which area, since names repeat', (tester) async {
      await practise('sub_20_gap');
      await practise('sub_100_gap');
      await pumpHome(tester);
      for (final (id, group) in [
        ('sub_20_gap', LessonGroup.upTo20),
        ('sub_100_gap', LessonGroup.upTo100),
      ]) {
        expect(
          find.descendant(
            of: find.byKey(Key('recent-$id')),
            matching: find.text(groupTitle(deL10n, group)),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('a tap opens the start sheet', (tester) async {
      await practise('add_10');
      await pumpHome(tester);
      await tester.tap(find.byKey(const Key('recent-add_10')));
      await tester.pumpAndSettle();

      expect(find.byType(StartLessonSheet), findsOneWidget);
    });
  });

  group('an area', () {
    testWidgets('start, finish, and be back in it with the new stars',
        (tester) async {
      await show({LessonGroup.upTo10});
      await pumpHome(tester);
      await openArea(tester, LessonGroup.upTo10);
      final title = lessonTitle(deL10n, lessonById('add_10'));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();
      expect(find.byType(PracticeScreen), findsOneWidget);

      for (var i = 0; i < 10; i++) {
        final task = tester.widget<TaskDisplay>(find.byType(TaskDisplay)).task;
        for (final digit in '${task.expected}'.split('')) {
          await tester.tap(find.byKey(Key('digit-$digit')));
          await tester.pump();
        }
        await tester.tap(find.byKey(const Key('submit')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.grid_view_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(AreaScreen), findsOneWidget);
      expect(totalOn(tester, find.byType(AppBar)).earned, 3);
      final tile = find.widgetWithText(LessonTile, title);
      expect(
        tester
            .widget<StarRow>(
                find.descendant(of: tile, matching: find.byType(StarRow)))
            .earned,
        3,
      );

      // And the way back out leads to the start screen.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(totalOn(tester, areaCard(LessonGroup.upTo10)).earned, 3);
      expect(recent(tester), ['add_10']);
    });

    testWidgets('the filter can be changed there and takes effect at once',
        (tester) async {
      await show({LessonGroup.upTo10});
      await practise('add_10');
      await pumpHome(tester);
      await openArea(tester, LessonGroup.upTo10);
      final before = find.byType(LessonTile).evaluate().length;

      await tester.tap(find.byIcon(Icons.filter_list_off));
      await tester.pumpAndSettle();
      // The assignment switch belongs to the start screen.
      expect(find.text('Erledigte Aufgaben ausblenden'), findsNothing);
      await tester.tap(
          find.text(lessonFilterTitle(deL10n, LessonFilter.mastered)));
      await tester.pumpAndSettle();

      expect(find.byType(LessonTile).evaluate(), hasLength(before - 1));
    });

    testWidgets('with everything filtered away says so', (tester) async {
      await show({LessonGroup.upTo10});
      for (final lesson in lessonsInGroup(LessonGroup.upTo10)) {
        await practise(lesson.id);
      }
      await setFilter(LessonFilter.mastered);
      await pump(tester, const AreaScreen(group: LessonGroup.upTo10));

      expect(find.text('Alles geschafft!'), findsOneWidget);
      expect(find.textContaining('kommen die Lektionen zurück'), findsOneWidget);
    });

    testWidgets('of a group that is off does not crash', (tester) async {
      await show({LessonGroup.upTo10});
      await pump(tester, const AreaScreen(group: LessonGroup.money));

      expect(tester.takeException(), isNull);
      expect(find.byType(LessonTile), findsNothing);
    });

    testWidgets('without a child is empty', (tester) async {
      container.read(activeUserProvider.notifier).logout();
      await pump(tester, const AreaScreen(group: LessonGroup.upTo10));

      expect(find.byType(AppBar), findsNothing);
    });
  });

  group('the times tables side by side', () {
    Rect tile(WidgetTester tester, String id) =>
        tester.getRect(find.byKey(Key('pair-$id')));

    Future<void> open(WidgetTester tester, Size size) => pump(
          tester,
          const AreaScreen(group: LessonGroup.timesTables),
          size: size,
        );

    testWidgets('one pair to a line on 960 dp', (tester) async {
      await open(tester, const Size(960, 600));

      final times = tile(tester, 'times_2');
      final divide = tile(tester, 'div_by_2');
      expect(divide.top, times.top);
      expect(divide.left, greaterThan(times.right));
      expect(tile(tester, 'times_5').top, greaterThan(times.bottom));
      expect(tile(tester, 'times_5').left, times.left);
      expect(tile(tester, 'div_plain').top, tile(tester, 'times_all').top);
    });

    testWidgets('two pairs to a line on 1280 dp', (tester) async {
      await open(tester, const Size(1280, 800));

      final tops = [
        for (final id in ['times_2', 'div_by_2', 'times_5', 'div_by_5'])
          tile(tester, id),
      ];
      expect(tops.map((r) => r.top).toSet(), hasLength(1));
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i].left, greaterThan(tops[i - 1].right));
      }
    });

    for (final size in const [Size(960, 600), Size(1280, 800)]) {
      testWidgets('a filtered lesson leaves its place empty at $size',
          (tester) async {
        await practise('times_2');
        await practise('div_by_5');
        await practise('times_10');
        await practise('div_by_10');
        await open(tester, size);
        final left = tile(tester, 'times_2').left;
        final right = tile(tester, 'div_by_2').left;

        await setFilter(LessonFilter.mastered);
        await tester.pumpAndSettle();

        // Dividing stays on the right, multiplying on the left.
        expect(find.byKey(const Key('pair-times_2')), findsNothing);
        expect(tile(tester, 'div_by_2').left, right);
        expect(find.byKey(const Key('pair-div_by_5')), findsNothing);
        if (size.width < 1160) expect(tile(tester, 'times_5').left, left);
        // A row gone entirely leaves no gap: 3 follows 5.
        expect(find.byKey(const Key('pair-times_10')), findsNothing);
        expect(find.byKey(const Key('pair-div_by_10')), findsNothing);
        final three = tile(tester, 'times_3');
        final five = tile(tester, 'times_5');
        expect(
          size.width < 1160 ? three.top - five.bottom : three.top - five.top,
          size.width < 1160 ? 16 : 166,
        );
      });
    }

    testWidgets('only one direction on is an ordinary grid', (tester) async {
      await show({LessonGroup.reverseTimesTables});
      await pump(
        tester,
        const AreaScreen(group: LessonGroup.reverseTimesTables),
      );

      expect(find.byKey(const Key('pair-div_by_2')), findsNothing);
      expect(find.byType(GridView), findsOneWidget);
      expect(find.text('Einmaleins rückwärts'), findsOneWidget);
    });
  });

  // Every area screen and the start screen with something practised in each,
  // in every language: an ellipsis is not a layout error, so the titles are
  // measured as well.
  group('layout', () {
    const sizes = [
      Size(1280, 800),
      Size(1600, 1000),
      Size(960, 600),
      Size(820, 420),
    ];

    Future<void> practiseEverywhere() async {
      for (final (index, group) in LessonGroup.values.indexed) {
        await practise(lessonsInGroup(group).first.id,
            daysAgo: index + 1, msPerTask: 125000);
      }
    }

    /// Texts cut short by their line limit, apart from [allowed].
    List<String> cut(WidgetTester tester) => [
          for (final element in find.byType(RichText).evaluate())
            if ((element.renderObject! as RenderParagraph).didExceedMaxLines)
              (element.widget as RichText).text.toPlainText(),
        ];

    for (final locale in AppLocalizations.supportedLocales) {
      final code = locale.languageCode;
      final l10n = lookupAppLocalizations(locale);
      for (final size in sizes) {
        testWidgets('start screen $code $size', (tester) async {
          await practiseEverywhere();
          await pump(tester, const LessonHomeScreen(),
              size: size, locale: locale);
          expect(tester.takeException(), isNull);
          expect(realFont, isTrue);

          for (final group in LessonGroup.values) {
            if (group == LessonGroup.reverseTimesTables) continue;
            final title = find.descendant(
                of: areaCard(group),
                matching: find.text(groupTitle(l10n, group)));
            await tester.ensureVisible(title);
            expect(
              tester
                  .renderObject<RenderParagraph>(find.descendant(
                      of: title, matching: find.byType(RichText)))
                  .didExceedMaxLines,
              isFalse,
              reason: groupTitle(l10n, group),
            );
          }
        });

        testWidgets('area screens $code $size', (tester) async {
          await practiseEverywhere();
          for (final group in LessonGroup.values) {
            await pump(tester, AreaScreen(key: ValueKey(group), group: group),
                size: size, locale: locale);
            expect(tester.takeException(), isNull, reason: '$group');
            // Lesson titles and the footer of a practised tile.
            final titles = {
              for (final lesson in lessonCatalog) lessonTitle(l10n, lesson),
            };
            expect(cut(tester).where(titles.contains), isEmpty,
                reason: '$group');
            expect(cut(tester).where((t) => RegExp(r'\d[.,]\d').hasMatch(t)),
                isEmpty,
                reason: '$group');
          }
        });
      }
    }
  });
}
