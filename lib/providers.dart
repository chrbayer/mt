/// Central Riverpod wiring: one database, repositories on top of it, and the
/// small amount of app-wide state (which child is currently logged in).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/db/app_database.dart';
import 'data/repositories/assignment_repository.dart';
import 'data/repositories/backup_repository.dart';
import 'data/repositories/session_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/stats_repository.dart';
import 'data/repositories/user_repository.dart';
import 'domain/assignment.dart';
import 'domain/history_range.dart';
import 'domain/lesson.dart';
import 'domain/practice_limit.dart';
import 'domain/task.dart';
import 'domain/task_count.dart';
import 'features/practice/feedback_sounds.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final userRepositoryProvider =
    Provider((ref) => UserRepository(ref.watch(databaseProvider)));

final sessionRepositoryProvider =
    Provider((ref) => SessionRepository(ref.watch(databaseProvider)));

final backupRepositoryProvider =
    Provider((ref) => BackupRepository(ref.watch(databaseProvider)));

final statsRepositoryProvider =
    Provider((ref) => StatsRepository(ref.watch(databaseProvider)));

final settingsRepositoryProvider =
    Provider((ref) => SettingsRepository(ref.watch(databaseProvider)));

final assignmentRepositoryProvider =
    Provider((ref) => AssignmentRepository(ref.watch(databaseProvider)));

/// Key for the per-lesson run length: one child, one lesson.
typedef LessonKey = ({int userId, String lessonId});

final lessonTaskCountProvider = StreamProvider.family<int?, LessonKey>(
  (ref, key) => ref
      .watch(settingsRepositoryProvider)
      .watchLessonTaskCount(key.userId, key.lessonId),
);

/// How long the next run of this lesson should be, with all four levels
/// resolved: an open assignment for this lesson, then this lesson, then this
/// child, then everyone.
///
/// Loading until every level has answered - a made-up value would show one
/// number and then jump to another.
final resolvedTaskCountProvider =
    Provider.family<AsyncValue<int>, LessonKey>((ref, key) {
  final global = ref.watch(preferencesProvider);
  final perLesson = ref.watch(lessonTaskCountProvider(key));
  final assignment = ref.watch(assignmentForLessonProvider(key));
  final user = ref.watch(activeUserProvider);

  if (!global.hasValue || !perLesson.hasValue || !assignment.hasValue) {
    return const AsyncLoading();
  }
  return AsyncData(
    resolveTaskCount(
      forAssignment: assignment.value?.taskCount,
      forLesson: perLesson.value,
      forProfile: user?.defaultTaskCount,
      global: global.value!.defaultTaskCount,
    ),
  );
});

/// Every assignment still open for one child - the child screen's "Deine
/// Aufgaben" and the profile tile's badge both read this.
final openAssignmentsProvider = StreamProvider.family<List<Assignment>, int>(
  (ref, userId) => ref
      .watch(assignmentRepositoryProvider)
      .watchAssignments(userId: userId, openOnly: true),
);

/// The one open assignment for this child and this lesson, or null. At most
/// one is expected to matter at a time - an assignment is never edited, only
/// ended and replaced.
///
/// Built on [openAssignmentsProvider]'s `.future` rather than awaiting the
/// repository's stream directly: awaiting a drift stream's `.first` inside a
/// widget test deadlocks, because nothing pumps it (the same trap
/// `task_count_priority_test.dart` already works around). Going through a
/// `StreamProvider` and its Riverpod-managed `.future` does not have that
/// problem - `usersProvider.future` and `preferencesProvider.future` are read
/// the same way elsewhere in this file.
final assignmentForLessonProvider =
    FutureProvider.family<Assignment?, LessonKey>((ref, key) async {
  final assignments =
      await ref.watch(openAssignmentsProvider(key.userId).future);
  for (final a in assignments) {
    if (a.lessonIds.contains(key.lessonId)) return a;
  }
  return null;
});

/// Every assignment for one child, open or already ended, or for every child
/// when [userId] is null - what the parent tab lists.
final assignmentsProvider = StreamProvider.family<List<Assignment>, int?>(
  (ref, userId) =>
      ref.watch(assignmentRepositoryProvider).watchAssignments(userId: userId),
);

/// One assignment's progress: where the period running right now stands for
/// each of its lessons, and - for the parent tab - whether every closed
/// period since it started was met.
///
/// Computed once from the whole run history of this child and these lessons,
/// not once per period and not once per lesson: the row set is already small
/// (see [AssignmentRepository]), so asking the database once beats asking it
/// N times.
class AssignmentStats {
  final Assignment assignment;

  /// The lessons the catalogue still knows, in the assignment's own order.
  final List<LessonSpec> lessons;

  final AssignmentPeriod currentPeriod;

  /// Where the running period stands, per lesson id.
  final Map<String, AssignmentProgress> current;

  /// The same without a deadline, for a single assignment that is carried
  /// over: making it up afterwards finishes it, even though the day it
  /// belonged to stays missed. Identical to [current] for everything else.
  final Map<String, AssignmentProgress> everSince;

  /// Every closed period, oldest first, true where **every** lesson was met.
  final List<bool> closed;

  /// How many closed periods each lesson met, by lesson id.
  ///
  /// Without this the dot strip says a period was missed but not by which
  /// lesson - and since an assignment can name several, that is now the
  /// usual case. "Einmaleins 12, Geld 9 von 15" points at the one to talk
  /// about.
  final Map<String, int> closedMetByLesson;

  const AssignmentStats({
    required this.assignment,
    required this.lessons,
    required this.currentPeriod,
    required this.current,
    required this.everSince,
    required this.closed,
    required this.closedMetByLesson,
  });

  /// Whether the running period is done - every lesson, not just one.
  bool get met => allLessonsMet(current);

  /// Whether the assignment is finished at all, made-up work included. The
  /// same as [met] unless it is a single one being carried over.
  bool get settled => allLessonsMet(everSince);

  int get closedMet => closed.where((met) => met).length;

  /// What to show for one lesson: the running period normally, and what has
  /// been done since the start once a carried-over assignment is overdue.
  AssignmentProgress? progressOf(String lessonId) =>
      assignment.carryOver ? everSince[lessonId] : current[lessonId];
}

/// Null when the assigned lesson is one this version no longer knows - an
/// older backup, a dropped lesson - the same reason `lessonByIdOrNull`
/// exists: nothing here can be measured against a lesson that is not there.
final assignmentStatsProvider =
    StreamProvider.family<AssignmentStats?, Assignment>((ref, a) {
  final lessons = [
    for (final id in a.lessonIds) ?lessonByIdOrNull(id),
  ];
  // Not one lesson of it is in this catalogue - an older backup, a lesson
  // dropped in an update. Nothing here can be measured, and guessing would
  // be worse than saying so.
  if (lessons.isEmpty) return Stream.value(null);

  final repo = ref.watch(assignmentRepositoryProvider);
  final now = ref.watch(clockProvider)();
  final currentPeriod = periodAt(a, now);

  return repo.watchRunsFor(a, sinceMs: a.createdAtMs).map((rows) {
    final byLesson = {
      for (final entry in rows.entries)
        entry.key: [for (final row in entry.value) row.facts],
    };
    // Walked once, not twice: the per-lesson tally and the "every lesson"
    // verdict come out of the same pass over the closed periods.
    final closed = <bool>[];
    final metByLesson = {for (final id in a.lessonIds) id: 0};
    for (final period in closedPeriods(a, now)) {
      final byLessonHere = progressByLesson(
        a: a,
        period: period,
        runsByLesson: byLesson,
      );
      closed.add(allLessonsMet(byLessonHere));
      for (final entry in byLessonHere.entries) {
        if (entry.value.met) metByLesson[entry.key] = metByLesson[entry.key]! + 1;
      }
    }

    final current = progressByLesson(
      a: a,
      period: currentPeriod,
      runsByLesson: byLesson,
    );
    return AssignmentStats(
      assignment: a,
      lessons: lessons,
      currentPeriod: currentPeriod,
      current: current,
      // The same question with the deadline lifted. One call of the same
      // rule rather than a second copy of it - what counts as a qualifying
      // run must not be written down twice.
      everSince: a.carryOver
          ? progressByLesson(
              a: a,
              period: AssignmentPeriod(
                startMs: currentPeriod.startMs,
                dueMs: 1 << 62,
              ),
              runsByLesson: byLesson,
            )
          : current,
      closed: closed,
      closedMetByLesson: metByLesson,
    );
  });
});

/// Whether the daily cap from #16 must step aside for this child and this
/// lesson right now: there is an open assignment for it, and the period
/// running now has not met its goal yet.
///
/// A future, not a stream, for the same reason [scoredRunLimitProvider] is:
/// `PracticeScreen._prepare()` reads it once before a run starts and never
/// re-judges it while the run is under way.
final openAssignmentProvider =
    FutureProvider.family<bool, LessonKey>((ref, key) async {
  final a = await ref.watch(assignmentForLessonProvider(key).future);
  if (a == null) return false;
  final stats = await ref.watch(assignmentStatsProvider(a).future);
  // This lesson's own share of the assignment, not the assignment as a
  // whole: the cap steps aside for the lesson still being worked at.
  final progress = stats?.progressOf(key.lessonId);
  return progress != null && !progress.met;
});

final usersProvider = StreamProvider<List<User>>(
  (ref) => ref.watch(userRepositoryProvider).watchUsers(),
);

final preferencesProvider = StreamProvider<AppPreferences>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// The child currently practising. Intentionally not persisted: the app
/// always starts at the profile picker so the next child taps their own tile.
class ActiveUser extends Notifier<User?> {
  @override
  User? build() => null;

  void select(User user) => state = user;

  void logout() => state = null;

  /// Keeps the cached profile in sync after a rename or avatar change.
  void refresh(List<User> users) {
    final current = state;
    if (current == null) return;
    final match = users.where((u) => u.id == current.id).firstOrNull;
    if (match == null) {
      state = null;
    } else if (match != current) {
      state = match;
    }
  }
}

final activeUserProvider = NotifierProvider<ActiveUser, User?>(ActiveUser.new);

final lessonStatsProvider = StreamProvider.family<Map<String, LessonStat>, int>(
  (ref, userId) => ref.watch(statsRepositoryProvider).watchLessonStats(userId),
);

final leaderboardProvider =
    StreamProvider.family<List<LeaderboardEntry>, String>(
  (ref, lessonId) =>
      ref.watch(statsRepositoryProvider).watchLeaderboard(lessonId),
);

/// Key for [progressProvider]: one child's curve in one lesson.
typedef ProgressKey = ({int userId, String lessonId});

final progressProvider =
    StreamProvider.family<List<ProgressPoint>, ProgressKey>(
  (ref, key) => ref.watch(statsRepositoryProvider).watchProgress(
        userId: key.userId,
        lessonId: key.lessonId,
      ),
);

/// What the parent area's run log is narrowed to: one child or all of them,
/// how far back, and whether runs a parent has taken out are shown as well.
typedef HistoryKey = ({int? userId, HistoryRange range, bool deleted});

/// The parent area's run log.
///
/// The day boundary comes from [clockProvider] through [historySince], so
/// "Heute" means the same day everything else in the app means - and it is
/// re-read whenever [dayStartProvider] is, since that is what notices a
/// night has passed.
final historyProvider =
    StreamProvider.family<List<HistoryEntry>, HistoryKey>((ref, key) {
  ref.watch(dayStartProvider);
  final since = historySince(key.range, ref.watch(clockProvider)());
  return ref.watch(statsRepositoryProvider).watchHistory(
        userId: key.userId,
        sinceMs: since,
        includeDeleted: key.deleted,
      );
});

/// How many abandoned runs the log's current filters cover.
///
/// Its own query, not a count of what is on screen: the list stops at two
/// hundred rows and the button must not promise fewer than it removes.
final abandonedCountProvider =
    StreamProvider.family<int, HistoryKey>((ref, key) {
  ref.watch(dayStartProvider);
  final since = historySince(key.range, ref.watch(clockProvider)());
  return ref
      .watch(statsRepositoryProvider)
      .watchAbandonedCount(userId: key.userId, sinceMs: since);
});

/// One row per profile for the overview across all children.
final userSummariesProvider = StreamProvider<List<UserSummary>>(
  (ref) => ref.watch(statsRepositoryProvider).watchUserSummaries(),
);

/// Every lesson that has a ranking, freshest first.
final allLeaderboardsProvider = StreamProvider<List<LessonLeaderboard>>(
  (ref) => ref.watch(statsRepositoryProvider).watchAllLeaderboards(),
);

/// Stars per child, counting each lesson's best run once.
final starTotalsProvider = StreamProvider<Map<int, int>>(
  (ref) => ref.watch(statsRepositoryProvider).watchStarTotals(),
);

/// Bolts per child, counting each lesson's best run once.
final boltTotalsProvider = StreamProvider<Map<int, int>>(
  (ref) => ref.watch(statsRepositoryProvider).watchBoltTotals(),
);

/// Whether the active child may start another run right now.
///
/// Re-emits when a run is stored, and once more exactly when the break is
/// over - a screen that says "Pause bis 15:20" has to unlock itself at 15:20
/// without anyone tapping anything. It ticks only while blocked; while
/// practice is allowed nothing changes on its own.
/// The wall clock, so a test can decide what time it is.
///
/// Only the practice cap needs this: it is the one rule that changes with the
/// passing of time alone, without anybody touching the app.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Start of the current day in epoch milliseconds: the one boundary every
/// rule that counts "today" reads.
///
/// Cached until something invalidates it, and [refreshDay] is what does -
/// from the app coming back to the foreground, and from the one binding
/// check in `PracticeScreen._prepare()`.
///
/// It used to be worked out inside each of those rules, once, from
/// [clockProvider]. That froze it on whatever day the provider was first
/// built. On a tablet the app lives for days, so practice from Monday kept
/// counting towards Tuesday's total and the daily cap locked a child out
/// over time they had not spent that day. What hid it was that the only
/// wake-up in the app fired while a child was **already blocked** - so the
/// day rolled over exactly when it was least needed, and never otherwise.
///
/// Deliberately no timer of its own. A pending alarm keeps the app and every
/// widget test awake, which is why the break alarm below is only ever set
/// when there is something to wake up for.
final dayStartProvider = Provider<int>((ref) {
  final now = ref.watch(clockProvider)();
  return DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
});

/// Re-reads the day boundary, and with it everything counted against it.
///
/// Called from the one place that reliably marks the passing of a night:
/// the app coming back to the foreground. Invalidating it from inside a run
/// being prepared looked tempting and was worse than the bug - the screen
/// under it watches the allowance, so the rebuild it set off never settled.
///
/// The allowance is asked again as well, and not just through the day
/// boundary: on the same day that boundary comes back unchanged, Riverpod
/// sees an equal value and tells nobody. The break alarm is no help either -
/// a Dart [Timer] runs on the monotonic clock, which stands still while an
/// Android tablet sleeps. A child locked at 11:00 and picking the tablet up
/// again at 13:00 was still told "weiter um 11:15 - gleich".
void refreshDay(WidgetRef ref) {
  ref.invalidate(dayStartProvider);
  ref.invalidate(practiceAllowanceForProvider);
}

/// How many runs of one lesson may still earn something today, for one
/// child: their own cap where they have one, the app-wide one where not.
///
/// Zero means no cap. Awaited rather than guessed for the same reason the
/// time limits are: while the profile is loading, nobody knows.
final scoredRunLimitProvider =
    FutureProvider.family<int, int>((ref, userId) async {
  final users = await ref.watch(usersProvider.future);
  final preferences = await ref.watch(preferencesProvider.future);
  final user = users.where((u) => u.id == userId).firstOrNull;
  return resolveScoredRuns(
    global: preferences.scoredRunsPerLesson,
    scoredRuns: user?.scoredRunsPerLesson,
  );
});

/// How often one lesson counted for one child today, and how often it still
/// may. Null when there is no cap at all - then there is nothing to say.
final scoredRunsTodayProvider = StreamProvider.family<({int used, int left})?,
    ({int userId, String lessonId})>((ref, key) async* {
  final limit = await ref.watch(scoredRunLimitProvider(key.userId).future);
  // Null means "nothing to say about a cap here". No cap set is one such
  // case; a lesson the cap does not apply to at all is the other - the first
  // steps are exempt, so telling a child their fourth go at counting apples
  // no longer counts would be both discouraging and untrue.
  if (limit <= 0 || lessonByIdOrNull(key.lessonId)?.scored == false) {
    yield null;
    return;
  }
  final dayStartMs = ref.watch(dayStartProvider);
  yield* ref
      .watch(statsRepositoryProvider)
      .watchScoredRunsToday(
        userId: key.userId,
        lessonId: key.lessonId,
        dayStartMs: dayStartMs,
      )
      .map((used) => (used: used, left: limit - used < 0 ? 0 : limit - used));
});

/// The app's sounds, created once and kept.
///
/// One instance for the whole app rather than one per practice screen: three
/// audio pipelines were being built and torn down on every run, for sounds
/// that are 35 to 300 ms long. It is also the safer shape - the screen can no
/// longer throw its players away while the next screen is building new ones.
final feedbackSoundsProvider = Provider<FeedbackSounds>((ref) {
  final sounds = FeedbackSounds();
  ref.onDispose(sounds.dispose);
  return sounds;
});

/// Whether one stored run was allowed to earn anything. Read on the result
/// screen, which otherwise has no way of knowing that this run was the
/// fourth of the day.
final sessionScoredProvider =
    FutureProvider.family<bool, int>((ref, sessionId) async {
  final session =
      await ref.watch(sessionRepositoryProvider).sessionById(sessionId);
  return session?.scored ?? true;
});

final practiceAllowanceForProvider =
    StreamProvider.family<PracticeAllowance, int>((ref, userId) async* {
  // Awaited, not read off an AsyncValue: while the profile or the app-wide
  // limits are still loading there is no telling whether this child is
  // capped, and answering "not capped" opens a door about to close. The
  // screens wait; they do not guess.
  final users = await ref.watch(usersProvider.future);
  final preferences = await ref.watch(preferencesProvider.future);

  final user = users.where((u) => u.id == userId).firstOrNull;
  if (user == null) {
    yield PracticeAllowance.unlimited;
    return;
  }

  final limits = resolvePracticeLimits(
    global: preferences.limits,
    stretchMinutes: user.practiceLimitMinutes,
    breakMinutes: user.breakMinutes,
    dailyMinutes: user.dailyLimitMinutes,
  );
  if (limits.stretchMinutes <= 0 && limits.dailyMinutes <= 0) {
    yield PracticeAllowance.unlimited;
    return;
  }

  final now = ref.watch(clockProvider);
  final stretches = ref.watch(statsRepositoryProvider).watchPracticeStretch(
        userId: user.id,
        breakMinutes: limits.breakMinutes,
        // From dayStartProvider, which moves on by itself: worked out here
        // it stayed frozen on the day this provider was first built.
        dayStartMs: ref.watch(dayStartProvider),
      );

  // Waking up at the end of a break rebuilds the whole provider rather than
  // re-judging the old numbers. Midnight is not this alarm's job - that is
  // what dayStartProvider is for, and it wakes up whether or not anybody is
  // currently blocked.
  //
  // An explicit Timer, not an await inside the generator - only this one
  // really stops once nobody is listening, and a pending alarm keeps both the
  // app and every widget test awake.
  Timer? alarm;
  ref.onDispose(() => alarm?.cancel());

  yield* stretches.map((stretch) {
    final allowance = practiceAllowance(
      limitMinutes: limits.stretchMinutes,
      breakMinutes: limits.breakMinutes,
      practisedMs: stretch.practisedMs,
      lastFinishedAt: stretch.lastFinishedAt,
      now: now(),
      dailyLimitMinutes: limits.dailyMinutes,
      practisedTodayMs: stretch.todayMs,
    );

    alarm?.cancel();
    final until = allowance.breakUntil;
    if (until != null) {
      final left = until.difference(now());
      alarm = Timer(
        left.isNegative ? Duration.zero : left + const Duration(seconds: 1),
        () {
          // The day boundary first: when this alarm is midnight, the day
          // itself has changed, and re-running only this provider would ask
          // the same question against yesterday's boundary.
          ref.invalidate(dayStartProvider);
          ref.invalidateSelf();
        },
      );
    }
    return allowance;
  });
});

/// What a screen has to know before it offers to start a run: whether it may
/// start, and, when not, what to say about it.
///
/// One implementation for all three doors into a run - start dialog,
/// "Nochmal" and the recommendation - because three copies of the same
/// question drift apart, and the third one already had.
typedef PracticeGate = ({bool mayStart, PracticeAllowance? pause});

/// While the limits are still being read the answer is **no**, and there is
/// nothing to explain yet: the same rule as for the run length, where
/// inventing a value made the choice jump. Here inventing "allowed" would
/// open a door that is about to close.
final practiceGateProvider = Provider<PracticeGate>((ref) {
  final allowance = ref.watch(practiceAllowanceProvider).value;
  if (allowance == null) return (mayStart: false, pause: null);
  return (
    mayStart: allowance.allowed,
    pause: allowance.allowed ? null : allowance,
  );
});

/// The same, for the child currently practising.
final practiceAllowanceProvider = Provider<AsyncValue<PracticeAllowance>>((ref) {
  final user = ref.watch(activeUserProvider);
  if (user == null) return const AsyncData(PracticeAllowance.unlimited);
  return ref.watch(practiceAllowanceForProvider(user.id));
});

/// What each child has practised today, per the app's own clock.
final practisedTodayProvider = StreamProvider<Map<int, int>>((ref) {
  final now = ref.watch(clockProvider)();
  return ref.watch(statsRepositoryProvider).watchPractisedToday(
        DateTime(now.year, now.month, now.day).millisecondsSinceEpoch,
      );
});

/// Days practised in a row, per child.
final streaksProvider = StreamProvider<Map<int, int>>(
  (ref) => ref.watch(statsRepositoryProvider).watchStreaks(),
);

/// Practice per day and child over the last 30 days.
final activityProvider = StreamProvider<List<ActivityPoint>>(
  (ref) => ref.watch(statsRepositoryProvider).watchActivity(),
);

/// Key for [reviewTasksProvider]: what one child struggles with in one lesson.
typedef ReviewKey = ({int userId, String lessonId});

/// Calculations to weave back into the next run of a lesson. Empty when the
/// child has the review switched off, or has not practised the lesson yet.
final reviewTasksProvider = FutureProvider.family<List<Task>, ReviewKey>(
  (ref, key) async {
    final user = await ref.watch(userRepositoryProvider).findUser(key.userId);
    if (user == null || !user.reviewHardTasks) return const [];

    final hard = await ref.watch(statsRepositoryProvider).hardTasksInLesson(
          userId: key.userId,
          lessonId: key.lessonId,
        );
    return [
      for (final task in hard)
        // A backup from a newer version may name a form this one lacks.
        if (TaskForm.values.asNameMap()[task.form] case final form?)
          Task(
            a: task.a,
            b: task.b,
            op: Operation.values.byName(task.op),
            form: form,
            c: task.c,
            op2: task.op2 == null ? null : Operation.values.byName(task.op2!),
          )
    ];
  },
);

final hardestTasksProvider = FutureProvider.family<List<HardTask>, int>(
  (ref, userId) => ref.watch(statsRepositoryProvider).hardestTasks(userId: userId),
);
