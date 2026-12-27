import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../data/repositories/user_repository.dart';
import '../../domain/assignment.dart';
import '../../domain/group_visibility.dart';
import '../../domain/lesson.dart';
import '../../domain/scoring.dart';
import '../../domain/task_count.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../common/amount_choice.dart';
import '../../l10n/l10n.dart';
import '../../l10n/lesson_texts.dart';
import '../../l10n/formatters.dart';

/// How many qualifying runs an assignment may ask for. A handful of options,
/// not a free number - one clean run is already a real goal, and asking for
/// more than ten in one period is asking for a different kind of app.
const List<int> _runOptions = [1, 2, 3, 5, 7, 10];

/// Pick a child, a lesson, a rhythm and the four requirements - or change
/// the requirements of one that already exists.
///
/// In edit mode child and lesson are shown but not offered: those two are
/// what an assignment **is**, and swapping them would leave the statistics
/// describing runs that were never assigned. Everything else is fair game,
/// and because nothing is frozen, changing it re-judges the periods already
/// behind it. That is the point of changing a requirement.
class AssignmentEditor extends ConsumerStatefulWidget {
  /// The assignment being changed, or null when a new one is being made.
  final Assignment? existing;

  /// An ended or expired assignment to copy every value from, for "Erneut
  /// stellen": the result is a **new** assignment, not this one reopened. A
  /// repeating assignment would otherwise count the whole pause as a run of
  /// missed periods, and a single one needs a new day picked anyway - so the
  /// old one is left exactly as it was, statistics included, and a fresh one
  /// starts from nothing.
  final Assignment? template;

  const AssignmentEditor({super.key, this.existing, this.template})
      : assert(existing == null || template == null);

  static Future<void> show(
    BuildContext context, {
    Assignment? existing,
    Assignment? template,
  }) =>
      showDialog<void>(
        context: context,
        builder: (_) =>
            AssignmentEditor(existing: existing, template: template),
      );

  @override
  ConsumerState<AssignmentEditor> createState() => _AssignmentEditorState();
}

class _AssignmentEditorState extends ConsumerState<AssignmentEditor> {
  /// The assignment to read starting values from, whichever role it plays:
  /// the one being changed, or the one being copied.
  Assignment? get _source => widget.existing ?? widget.template;

  late int? _userId = _source?.userId;
  late final Set<String> _lessonIds = {...?_source?.lessonIds};
  late AssignmentRhythm _rhythm = _source?.rhythm ?? AssignmentRhythm.daily;
  late bool _repeats = _source?.repeats ?? true;
  // A template's own day is the point of the old assignment, not of the new
  // one - "erneut stellen" starts today, the same as any other new single
  // assignment does.
  late DateTime _onDay = DateTime.fromMillisecondsSinceEpoch(
      widget.existing?.onDayMs ?? DateTime.now().millisecondsSinceEpoch);
  late bool _carryOver = _source?.carryOver ?? false;
  late int _runs = _source?.runs ?? 1;
  late int _taskCount = _source?.taskCount ?? fallbackTaskCount;
  late int _minStars = _source?.minStars ?? 0;
  late int _minBolts = _source?.minBolts ?? 0;

  bool get _editing => widget.existing != null;

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(usersProvider).value ?? const <User>[];
    // Only the areas this child has. Before one is picked there is nothing to
    // go by, so the whole catalogue stands there.
    final child = users.where((user) => user.id == _userId).firstOrNull;
    final offered = assignableLessons(
      visible: child?.visibleGroups.toSet() ?? LessonGroup.values.toSet(),
      alreadyChosen: _lessonIds,
    );
    // Which of the chosen lessons the child has already finished in the
    // period running now - shown ticked and dimmed in the picker, so a
    // parent adding a lesson can see what is already behind them.
    final done = widget.existing == null
        ? const <String>{}
        : {
            for (final entry in (ref
                        .watch(assignmentStatsProvider(widget.existing!))
                        .value
                        ?.current ??
                    const <String, AssignmentProgress>{})
                .entries)
              if (entry.value.met) entry.key,
          };
    // No bolts are earned where nothing is timed, so a bolt requirement
    // would be a wish nobody can fail to grant. One unscored lesson among
    // them is enough to take the row away - the bar has to be reachable for
    // every lesson the assignment names.
    final anyUnscored = _lessonIds
        .any((id) => lessonByIdOrNull(id)?.scored == false);
    // Options start at minTasksForAward: below it a run earns no stars and
    // no bolts at all, so "mindestens 2 Sterne" would be a goal nobody could
    // ever reach.
    final taskCountOptions =
        selectableTaskCounts.where((c) => c >= minTasksForAward).toList();

    return Dialog(
      insetPadding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                  _editing
                      ? context.l10n.editorTitleEdit
                      : widget.template != null
                          ? context.l10n.editorTitleAgain
                          : context.l10n.editorTitleNew,
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),
              Text(context.l10n.editorChild,
                  style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 8),
              // Fixed while editing, and shown rather than hidden: a parent
              // has to see whose assignment they are changing.
              if (_editing)
                _Fixed(
                  users
                          .where((u) => u.id == _userId)
                          .map((u) => '${u.avatar}  ${u.name}')
                          .firstOrNull ??
                      context.l10n.editorUnknownChild,
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final user in users)
                      ChoiceChip(
                        label: Text('${user.avatar}  ${user.name}',
                            style: const TextStyle(fontSize: 18)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        selected: _userId == user.id,
                        onSelected: (_) => setState(() => _userId = user.id),
                      ),
                  ],
                ),
              const SizedBox(height: 20),
              Text(context.l10n.editorLessons,
                  style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 4),
              Text(
                context.l10n.editorLessonsNote,
                style: const TextStyle(fontSize: 17, color: AppColors.textMuted),
              ),
              const SizedBox(height: 8),
              // Its own scroller with a fixed height: seventy-odd lessons do
              // not belong in a dialog that already scrolls, and a dropdown
              // cannot hold a multiple choice.
              Container(
                height: 240,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.divider, width: 1.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: [
                    for (final group in LessonGroup.values)
                      if (offered.any((l) => l.group == group)) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                          child: Text(
                            groupTitle(context.l10n, group),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        for (final option
                            in offered.where((l) => l.group == group))
                          _LessonChoice(
                            lesson: option,
                            selected: _lessonIds.contains(option.id),
                            done: done.contains(option.id),
                            onChanged: (on) => setState(() {
                              if (on) {
                                _lessonIds.add(option.id);
                              } else {
                                _lessonIds.remove(option.id);
                              }
                            }),
                          ),
                      ],
                  ],
                ),
              ),
              if (_lessonIds.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    context.l10n.editorNoLesson,
                    style:
                        const TextStyle(fontSize: 17, color: AppColors.wrong),
                  ),
                ),
              const SizedBox(height: 20),
              // Two questions, not one: what a period is, and whether it
              // comes round again. Squeezed into a single list of rhythms it
              // would have grown a value for every new idea.
              Text(context.l10n.editorPeriod,
                  style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 8),
              SegmentedButton<AssignmentRhythm>(
                segments: [
                  ButtonSegment(
                    value: AssignmentRhythm.daily,
                    label: Text(context.l10n.editorOneDay),
                  ),
                  ButtonSegment(
                    value: AssignmentRhythm.weekly,
                    label: Text(context.l10n.editorOneWeek),
                  ),
                ],
                selected: {_rhythm},
                onSelectionChanged: (selection) =>
                    setState(() => _rhythm = selection.first),
              ),
              const SizedBox(height: 16),
              Text(context.l10n.editorRepetition,
                  style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                      value: true, label: Text(context.l10n.editorEveryTime)),
                  ButtonSegment(
                      value: false, label: Text(context.l10n.editorOnce)),
                ],
                selected: {_repeats},
                onSelectionChanged: (selection) => setState(() {
                  _repeats = selection.first;
                  // A repeating one brings a fresh one tomorrow anyway, so
                  // carrying it over would only pile up a debt.
                  if (_repeats) _carryOver = false;
                }),
              ),
              const SizedBox(height: 8),
              // No hour to pick: the period is the whole deadline. A finer
              // setting was precision nobody acted on, and a child does not
              // watch the clock.
              if (_repeats)
                Text(
                  _rhythm == AssignmentRhythm.daily
                      ? context.l10n.editorDailyNote
                      : context.l10n.editorWeeklyNote,
                  style: const TextStyle(
                      fontSize: 17, color: AppColors.textMuted),
                )
              else ...[
                Row(
                  children: [
                    Text(
                      _rhythm == AssignmentRhythm.daily
                          ? context.l10n
                              .editorOnDay(_dayLabel(context.l10n, _onDay))
                          : context.l10n.editorInWeek(
                              _dayLabel(context.l10n, _monday(_onDay))),
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: _pickDay,
                      child: Text(context.l10n.editorPickDay),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                SwitchListTile(
                  value: _carryOver,
                  onChanged: (on) => setState(() => _carryOver = on),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.editorCarryOver,
                      style: const TextStyle(fontSize: 19)),
                  subtitle: Text(
                    context.l10n.editorCarryOverNote,
                    style: const TextStyle(
                        fontSize: 16, color: AppColors.textMuted),
                  ),
                ),
              ],
              const Divider(height: 32),
              Text(context.l10n.editorRuns,
                  style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 8),
              AmountChoice(
                value: _runs,
                options: _runOptions,
                zeroIsNoLimit: false,
                labelFor: (v) => '$v×',
                onChanged: (v) => setState(() => _runs = v ?? _runs),
              ),
              const SizedBox(height: 16),
              Text(context.l10n.editorTasksPerRun,
                  style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 8),
              AmountChoice(
                value: _taskCount,
                options: taskCountOptions,
                zeroIsNoLimit: false,
                labelFor: (v) => '$v',
                onChanged: (v) => setState(() => _taskCount = v ?? _taskCount),
              ),
              // Stars mean something everywhere, so that row always stands.
              // Bolts do not: nothing is timed in the first steps, so a bolt
              // requirement there would be a wish nobody can fail to grant -
              // and one such lesson among several is enough, because the bar
              // has to be reachable for every lesson the assignment names.
              ...[
                const SizedBox(height: 16),
                Text(context.l10n.editorMinStars,
                    style: const TextStyle(fontSize: 20)),
                const SizedBox(height: 8),
                AmountChoice(
                  value: _minStars,
                  options: const [0, 1, 2, 3],
                  zeroLabel: context.l10n.editorNoRequirement,
                  labelFor: (v) => '$v ★',
                  onChanged: (v) =>
                      setState(() => _minStars = v ?? _minStars),
                ),
                if (!anyUnscored) ...[
                  const SizedBox(height: 16),
                  Text(context.l10n.editorMinBolts,
                      style: const TextStyle(fontSize: 20)),
                  const SizedBox(height: 8),
                  AmountChoice(
                    value: _minBolts,
                    options: const [0, 1, 2, 3],
                    zeroLabel: context.l10n.editorNoRequirement,
                    labelFor: (v) => '$v ⚡',
                    onChanged: (v) =>
                        setState(() => _minBolts = v ?? _minBolts),
                  ),
                ],
              ],
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(context.l10n.commonCancel),
                  ),
                  const SizedBox(width: 16),
                  FilledButton(
                    // At least one lesson has to be left standing, whichever
                    // way one got here.
                    onPressed: _userId == null || _lessonIds.isEmpty
                        ? null
                        : () async {
                            final navigator = Navigator.of(context);
                            final repository =
                                ref.read(assignmentRepositoryProvider);
                            final chosen = _lessonIds.toList();
                            final bolts = anyUnscored ? 0 : _minBolts;
                            if (_editing) {
                              await repository.updateAssignment(
                                widget.existing!.id,
                                lessonIds: chosen,
                                rhythm: _rhythm,
                                repeats: _repeats,
                                onDayMs: _repeats
                                    ? null
                                    : _onDay.millisecondsSinceEpoch,
                                carryOver: _carryOver,
                                runs: _runs,
                                taskCount: _taskCount,
                                minStars: _minStars,
                                minBolts: bolts,
                              );
                            } else {
                              await repository.createAssignment(
                                userId: _userId!,
                                lessonIds: chosen,
                                rhythm: _rhythm,
                                repeats: _repeats,
                                onDayMs: _repeats
                                    ? null
                                    : _onDay.millisecondsSinceEpoch,
                                carryOver: _carryOver,
                                runs: _runs,
                                taskCount: _taskCount,
                                minStars: _minStars,
                                minBolts: bolts,
                              );
                            }
                            navigator.pop();
                          },
                    child: Text(_editing
                        ? context.l10n.editorSave
                        : context.l10n.editorCreate),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static DateTime _monday(DateTime day) =>
      DateTime(day.year, day.month, day.day - (day.weekday - 1));

  static String _dayLabel(AppLocalizations l10n, DateTime day) =>
      formatShortDay(l10n, day);

  Future<void> _pickDay() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _onDay,
      // A little way back, because a plan is sometimes written down after
      // the fact, and far enough forward for a school term.
      firstDate: DateTime(today.year, today.month, today.day - 7),
      lastDate: DateTime(today.year, today.month, today.day + 180),
    );
    if (picked != null) setState(() => _onDay = picked);
  }
}

/// A value that is part of what this assignment is, and therefore not up for
/// changing here: shown plainly, so it is clear which one is being edited.
class _Fixed extends StatelessWidget {
  final String text;

  const _Fixed(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
      );
}

/// One lesson in the picker: a checkbox, and a tick where the child has
/// already finished it in the period running now.
///
/// Done means dimmed and ticked, not disabled: a parent may well want to
/// take a finished lesson back out, and a row that refuses to be touched
/// would not say why.
class _LessonChoice extends StatelessWidget {
  final LessonSpec lesson;
  final bool selected;
  final bool done;
  final ValueChanged<bool> onChanged;

  const _LessonChoice({
    required this.lesson,
    required this.selected,
    required this.done,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => CheckboxListTile(
        value: selected,
        onChanged: (on) => onChanged(on ?? false),
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        title: Opacity(
          opacity: done ? 0.5 : 1,
          child: Row(
            children: [
              Flexible(
                child: Text(
                  lessonTitle(context.l10n, lesson),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17),
                ),
              ),
              if (done) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check_circle,
                    size: 18, color: AppColors.correct),
              ],
            ],
          ),
        ),
      );
}
