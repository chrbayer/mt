import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/data/db/app_database.dart';
import 'package:mathe_trainer/domain/assignment.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/practice_limit.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/domain/task_generator.dart';
import 'package:mathe_trainer/features/common/run_hints.dart';
import 'package:mathe_trainer/features/lessons/pause_notice.dart';
import 'package:mathe_trainer/features/practice/practice_screen.dart';
import 'package:mathe_trainer/features/practice/practice_controller.dart';
import 'package:mathe_trainer/features/practice/widgets/help_card.dart';
import 'package:mathe_trainer/features/practice/widgets/task_display.dart';
import 'package:mathe_trainer/features/result/result_screen.dart';
import 'package:mathe_trainer/l10n/l10n.dart';
import 'package:mathe_trainer/providers.dart';
import 'package:mathe_trainer/theme/app_theme.dart';

import '../support/real_font.dart';
import 'screens_layout_test.dart' show tabletSizes;

/// The help card under every lesson's task, and the result screen with
/// everything it can say at once - at every tablet size in every language.
void main() {
  setUpAll(loadRealFont);

  late AppDatabase db;
  late ProviderContainer container;

  Widget app(Locale locale, Widget home) => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: locale,
          supportedLocales: [locale],
          theme: buildAppTheme(),
          home: home,
        ),
      );

  void view(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  group('practice with help', () {
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      final users = container.read(userRepositoryProvider);
      final id =
          await users.createUser(name: 'Mia', avatar: '🦊', colorIndex: 0);
      container
          .read(activeUserProvider.notifier)
          .select((await users.findUser(id))!);
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    Future<void> tap(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(Key(key)));
      await tester.pump();
    }

    /// Submits one wrong answer through whatever pad the task brings.
    Future<void> miss(WidgetTester tester) async {
      TaskDisplay display() =>
          tester.widget<TaskDisplay>(find.byType(TaskDisplay));
      final task = display().task;
      if (task.form == TaskForm.moneyCompose) {
        await tap(tester, 'choice-0');
        await tap(tester, 'submit');
        return;
      }
      // One box or two, in whichever order this language fills them.
      for (var i = 0; i < 2; i++) {
        final field = display().activeField;
        if (task.form == TaskForm.clockPhrase &&
            field == AnswerField.primary) {
          await tap(tester, 'choice-${task.expected == 0 ? 1 : 0}');
        } else {
          final wrong = field == AnswerField.primary && task.expected == 1;
          await tap(tester, wrong ? 'digit-2' : 'digit-1');
          // The second box of a spoken time could be right by chance; the
          // wrong word already settles it.
        }
        await tap(tester, 'submit');
        if (task.expectedSecond == null) return;
      }
    }

    for (final locale in AppLocalizations.supportedLocales) {
      for (final size in tabletSizes.entries) {
        testWidgets(
            'tip and solution fit for every lesson on ${size.key} '
            'in ${locale.languageCode}', (tester) async {
          view(tester, size.value);
          for (final lesson in lessonCatalog) {
            await tester.pumpWidget(app(
              locale,
              PracticeScreen(
                key: ValueKey(lesson.id),
                lesson: lesson,
                taskCount: 5,
                seed: 3,
              ),
            ));
            await tester.pump();
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 100));
            final keypad =
                tester.getRect(find.byKey(const Key('submit')));
            final taskHeight =
                tester.getSize(find.byType(TaskDisplay)).height;

            for (var attempt = 1;
                attempt <= solutionAfterWrongAttempts;
                attempt++) {
              await miss(tester);
              await tester.pump(const Duration(milliseconds: 400));
              final reason = '${lesson.id} after $attempt';
              expect(tester.takeException(), isNull, reason: reason);
              expect(
                find.byType(HelpCard),
                attempt >= tipAfterWrongAttempts
                    ? findsOneWidget
                    : findsNothing,
                reason: reason,
              );
            }
            expect(tester.getRect(find.byKey(const Key('submit'))), keypad,
                reason: lesson.id);
            // A wide task is small to begin with, its width decides that;
            // the card must not take much more from it.
            expect(tester.getSize(find.byType(TaskDisplay)).height,
                greaterThanOrEqualTo(taskHeight * 0.6),
                reason: lesson.id);
            // The note boxes stay large enough to hit, help card or not.
            if (lesson.form == TaskForm.column ||
                lesson.form == TaskForm.writtenMulDiv) {
              final task =
                  tester.widget<TaskDisplay>(find.byType(TaskDisplay)).task;
              for (final index in task.noteSlots) {
                final finder = find.byKey(Key('carry-$index'));
                final slot = tester.getSize(finder);
                expect(slot.width, greaterThanOrEqualTo(48),
                    reason: lesson.id);
                // Not merely inside a task that was scaled down as a whole.
                expect(tester.getRect(finder).height, greaterThanOrEqualTo(48),
                    reason: lesson.id);
                expect(slot.height, greaterThanOrEqualTo(48),
                    reason: lesson.id);
              }
            }
          }
        });
      }
    }
  });

  group('the result screen with everything at once', () {
    late User mia;
    late int sessionId;
    const lessonId = 'add_100_carry';

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          streaksProvider.overrideWith((ref) => Stream.value({1: 12})),
          practiceGateProvider.overrideWithValue((
            mayStart: false,
            pause: PracticeAllowance(
              allowed: false,
              practisedMinutes: 25,
              limitMinutes: 20,
              breakUntil: DateTime.now().add(const Duration(minutes: 15)),
            ),
          )),
        ],
      );
      final users = container.read(userRepositoryProvider);
      mia = (await users.findUser(await users.createUser(
          name: 'Mia', avatar: '🦊', colorIndex: 0)))!;
      expect(mia.id, 1);
      container.read(activeUserProvider.notifier).select(mia);
      await container.read(assignmentRepositoryProvider).createAssignment(
        userId: mia.id,
        lessonIds: [lessonId],
        rhythm: AssignmentRhythm.daily,
        runs: 3,
        taskCount: 10,
        minStars: 3,
        minBolts: 3,
      );
      final sessions = container.read(sessionRepositoryProvider);
      final tasks = generateTasks(
          lesson: lessonById(lessonId), count: 10, seed: 1);
      for (var run = 0; run < 2; run++) {
        sessionId = await sessions.startSession(
            userId: mia.id, lessonId: lessonId, taskCount: 10, seed: run);
        await sessions.finishSession(
          sessionId: sessionId,
          completed: true,
          results: [
            for (final task in tasks)
              TaskResult(task: task, elapsedMs: 4000, wrongAttempts: 0),
          ],
        );
        await (db.update(db.sessions)..where((s) => s.id.equals(sessionId)))
            .write(SessionsCompanion(
          finishedAtMs: Value(
              DateTime.now().millisecondsSinceEpoch - (2 - run) * 1000),
        ));
      }
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    for (final locale in AppLocalizations.supportedLocales) {
      for (final size in tabletSizes.entries) {
        testWidgets('fits on ${size.key} in ${locale.languageCode}',
            (tester) async {
          view(tester, size.value);
          await tester.pumpWidget(app(
            locale,
            ResultScreen(
              lesson: lessonById(lessonId),
              sessionId: sessionId,
              taskCount: 10,
              totalMs: 90000,
              wrongAttempts: 23,
              wrongTasks: [
                for (var i = 0; i < 12; i++)
                  Task(
                    a: 47 + i,
                    b: 38,
                    op: Operation.add,
                    form: TaskForm.result,
                  ),
              ],
            ),
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final l10n = lookupAppLocalizations(locale);
          expect(find.byType(PauseNotice), findsOneWidget);
          expect(find.byType(AssignmentGoalHint), findsOneWidget);
          expect(find.text(l10n.resultStreak(12)), findsOneWidget);
          // At the right edge, not floating in the middle of the header.
          expect(tester.getRect(find.text(l10n.resultStreak(12))).right,
              closeTo(size.value.width - 40, 1));
          expect(find.text(l10n.resultTrickyHeading), findsOneWidget);
          expect(find.byIcon(Icons.trending_flat), findsOneWidget);
          // Nothing pushed the buttons off the screen.
          expect(tester.getRect(find.text(l10n.resultAgain)).bottom,
              lessThanOrEqualTo(size.value.height));
        });
      }
    }

    testWidgets('each tricky task once, with its solution', (tester) async {
      view(tester, const Size(1280, 800));
      const task =
          Task(a: 47, b: 38, op: Operation.add, form: TaskForm.result);
      const bees =
          Task(a: 2, b: 1, op: Operation.add, form: TaskForm.quantityAdd);
      await tester.pumpWidget(app(
        const Locale('de'),
        ResultScreen(
          lesson: lessonById(lessonId),
          sessionId: null,
          taskCount: 10,
          totalMs: 60000,
          wrongAttempts: 3,
          wrongTasks: const [task, bees, task],
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('47 + 38 = 85'), findsOneWidget);
      expect(find.text('🐝🐝 + 🐝 = 3'), findsOneWidget);
    });
  });
}
