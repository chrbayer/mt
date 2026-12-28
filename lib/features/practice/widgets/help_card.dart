import 'package:material_ui/material_ui.dart';

import '../../../domain/clock_speech.dart';
import '../../../domain/task.dart';
import '../../../domain/task_hint.dart';
import '../../../l10n/formatters.dart';
import '../../../l10n/hint_texts.dart';
import '../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../practice_controller.dart';

/// The calm card under a task that has been missed twice: first a way towards
/// the answer, after the third miss the answer itself - which the child still
/// types in.
///
/// No red and no word about mistakes: the answer box has said that already.
class HelpCard extends StatelessWidget {
  final Task task;
  final HelpLevel level;
  final bool clock24;

  const HelpCard({
    super.key,
    required this.task,
    required this.level,
    this.clock24 = false,
  });

  TaskHint _hint(AppLocalizations l10n) =>
      hintFor(task, clock24: clock24, currency: currencyOf(l10n));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final solution = level == HelpLevel.solution;
    final lines = solution
        ? [
            taskSolution(
              l10n,
              task,
              ClockSpeech.forLanguage(
                Localizations.localeOf(context).languageCode,
              ),
            ),
          ]
        : hintLines(l10n, task, _hint(l10n));
    // Calculations read larger than sentences.
    final hint = _hint(l10n);
    final words = !solution &&
        (hint is AdviceHint ||
            hint is RoundHint ||
            (hint is ConvertHint && hint.steps.isEmpty) ||
            (hint is MoneyConvertHint && hint.steps.isEmpty));

    const calculation = TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w600,
      color: AppColors.text,
    );
    // Column by column: up to four calculations, side by side in pairs so
    // that the task above stays large.
    final columns = !solution && (hint is ColumnHint || hint is TimesHint);
    // A division asks its question once; the numbers that follow share a line.
    final steps = !solution && hint is DivisionHint;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            solution ? Icons.edit_outlined : Icons.lightbulb_outline,
            size: 34,
            color: AppColors.primary,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // One line: a heading that wraps takes its height from the
                // task above.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    solution
                        ? l10n.practiceSolutionTitle
                        : columns || steps
                            ? '${l10n.practiceHintTitle} · ${lines.first}'
                            : l10n.practiceHintTitle,
                    style: const TextStyle(
                      fontSize: 20,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                if (columns)
                  for (var i = 1; i < lines.length; i += 2)
                    Row(
                      children: [
                        for (var j = i; j < i + 2; j++)
                          Expanded(
                            child: j < lines.length
                                ? Padding(
                                    // The two of a pair must not run into
                                    // each other when both are questions.
                                    padding: const EdgeInsets.only(right: 16),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child:
                                          Text(lines[j], style: calculation),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                      ],
                    )
                else if (steps) ...[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(lines[1], style: calculation),
                  ),
                  Wrap(
                    spacing: 28,
                    children: [
                      for (final line in lines.skip(2))
                        Text(line, style: calculation),
                    ],
                  ),
                ] else
                  for (final line in lines)
                    Text(
                      line,
                      style: words
                          ? calculation.copyWith(fontSize: 22)
                          : calculation,
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
