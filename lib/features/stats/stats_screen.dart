import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/stats_repository.dart';
import '../../domain/lesson.dart';
import '../../domain/task.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../common/load_failure.dart';
import '../common/star_row.dart';
import 'progress_chart.dart';
import '../../l10n/l10n.dart';
import '../../l10n/lesson_texts.dart';
import '../../l10n/formatters.dart';
import '../../l10n/task_texts.dart';

/// Personal statistics: where the child stands per lesson, how the times
/// developed, and which calculations still cost the most time.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  String? _selectedLessonId;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(activeUserProvider);
    if (user == null) return const Scaffold();

    final stats = ref.watch(lessonStatsProvider(user.id)).value ?? const {};
    final played = lessonCatalog.where((l) => stats.containsKey(l.id)).toList();
    final selected = _selectedLessonId ??
        (played.isNotEmpty ? played.first.id : null);

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.statsTitle(user.name))),
      body: played.isEmpty
          ? Center(
              child: Text(
                context.l10n.statsEmpty,
                style: const TextStyle(
                    fontSize: 24, color: AppColors.textMuted),
              ),
            )
          : Padding(
              padding: const EdgeInsets.fromLTRB(32, 8, 32, 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: _LessonTable(
                      lessons: played,
                      stats: stats,
                      selectedId: selected,
                      onSelect: (id) => setState(() => _selectedLessonId = id),
                    ),
                  ),
                  const SizedBox(width: 28),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.statsLearningCurve(lessonTitle(context.l10n, lessonById(selected!))),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.l10n.statsLearningCurveSub,
                          style: const TextStyle(
                              fontSize: 16, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          flex: 3,
                          child: ref
                              .watch(progressProvider(
                                  (userId: user.id, lessonId: selected)))
                              .when(
                                loading: () => const SizedBox.shrink(),
                                error: (_, _) => const LoadFailure(),
                                data: (points) =>
                                    ProgressChart(points: points),
                              ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          context.l10n.statsHardest,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          flex: 2,
                          child: ref.watch(hardestTasksProvider(user.id)).when(
                                loading: () => const SizedBox.shrink(),
                                error: (_, _) => const LoadFailure(),
                                data: (tasks) => _HardTasks(tasks: tasks),
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _LessonTable extends StatelessWidget {
  final List<LessonSpec> lessons;
  final Map<String, LessonStat> stats;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  const _LessonTable({
    required this.lessons,
    required this.stats,
    required this.selectedId,
    required this.onSelect,
  });

  /// Widest a value column gets, and the narrowest it may be squeezed to.
  ///
  /// Five columns of 92 plus a title need more room than a 960 dp tablet
  /// gives this half of the screen - it overflowed by eighteen pixels, and
  /// the layout tests never saw it because they only ran at the two roomy
  /// sizes. Rather than drop a column, they give way together.
  static const double _maxColumn = 92;
  static const double _minColumn = 62;

  /// What the lesson title needs before the columns may take any more.
  static const double _titleRoom = 120;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final column = ((constraints.maxWidth - 40 - _titleRoom) / 5)
          .clamp(_minColumn, _maxColumn);
      return _build(context, column);
    });
  }

  Widget _build(BuildContext context, double column) {
    return ListView.separated(
      itemCount: lessons.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 4),
            child: Row(
              children: [
                const Expanded(child: SizedBox()),
                _Head(context.l10n.statsHeadStars, width: column),
                _Head(context.l10n.statsHeadBest, width: column),
                _Head(context.l10n.statsHeadAverage, width: column),
                _Head(context.l10n.commonErrors, width: column),
                _Head(context.l10n.statsHeadRuns, width: column),
              ],
            ),
          );
        }
        final lesson = lessons[index - 1];
        final stat = stats[lesson.id]!;
        final selected = lesson.id == selectedId;

        return Material(
          color: selected ? AppColors.primary.withValues(alpha: 0.10)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => onSelect(lesson.id),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.divider,
                  width: selected ? 2.5 : 1.5,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lessonTitle(context.l10n, lesson),
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          groupTitle(context.l10n, lesson.group),
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Two rows of three, stacked: side by side they need 160 px
                  // of a 10" tablet's width, and the times next to them lose
                  // more than the icons gain.
                  SizedBox(
                    width: column,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        StarRow(earned: stat.bestStars, size: 20),
                        if (lesson.targetMsPerTask > 0)
                          BoltRow(earned: stat.bestBolts, size: 20),
                      ],
                    ),
                  ),
                  _Value(
                    lesson.scored ? formatPerTask(context.l10n, stat.bestScoreMs) : '–',
                    width: column,
                    strong: true,
                  ),
                  _Value(lesson.scored ? formatPerTask(context.l10n, stat.averageMs) : '–',
                      width: column),
                  _Value(context.l10n.commonPercent((stat.errorRate * 100).round()),
                      width: column),
                  _Value('${stat.runs}', width: column),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Head extends StatelessWidget {
  final String text;
  final double width;

  const _Head(this.text, {required this.width});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Text(
          text,
          textAlign: TextAlign.right,
          style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
        ),
      );
}

class _Value extends StatelessWidget {
  final String text;
  final bool strong;
  final double width;

  const _Value(this.text, {required this.width, this.strong = false});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Text(
          text,
          textAlign: TextAlign.right,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 20,
            fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
            color: strong ? AppColors.primary : AppColors.text,
          ),
        ),
      );
}

class _HardTasks extends StatelessWidget {
  final List<HardTask> tasks;

  const _HardTasks({required this.tasks});

  @override
  Widget build(BuildContext context) {
    // A backup from a newer version may name a form this one cannot draw.
    final known = [
      for (final task in tasks)
        if (TaskForm.values.asNameMap().containsKey(task.form)) task,
    ];
    if (known.isEmpty) {
      return Text(
        context.l10n.statsTooFewData,
        style: const TextStyle(fontSize: 18, color: AppColors.textMuted),
      );
    }
    return SingleChildScrollView(
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final hard in known)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.divider, width: 1.5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    taskExample(context.l10n, _task(hard)),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    formatPerTask(context.l10n, hard.averageMs),
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Rebuilds the task from the stored operands.
  ///
  /// `byName` rather than the old add/sub guess: that guess printed every
  /// multiplication as a subtraction, since it never considered `mul` or
  /// `div` at all.
  Task _task(HardTask hard) => Task(
        a: hard.a,
        b: hard.b,
        op: Operation.values.byName(hard.op),
        form: TaskForm.values.byName(hard.form),
        c: hard.c,
        op2: hard.op2 == null ? null : Operation.values.byName(hard.op2!),
      );
}
