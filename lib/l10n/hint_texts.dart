/// The words of the help after mistakes: the hint as lines of text, the
/// solution of a task, and a task together with its solution for the result
/// screen. The data comes from `domain/task_hint.dart`.
library;

import '../domain/clock_speech.dart';
import '../domain/lesson.dart';
import '../domain/task.dart';
import '../domain/task_hint.dart';
import 'formatters.dart';
import 'l10n.dart';
import 'task_texts.dart';

/// The hint for [task] as the lines shown on the help card.
List<String> hintLines(AppLocalizations l10n, Task task, TaskHint hint) =>
    switch (hint) {
      AdviceHint(:final advice) => [_advice(l10n, task, advice)],
      StepHint(:final steps, :final money, :final units) => [
          for (final step in steps)
            _step(l10n, step, money, units: units),
        ],
      RoundHint(:final number, :final low, :final high, :final halfway) => [
          halfway
              ? l10n.hintRoundHalfway(number, low, high)
              : l10n.hintRoundBetween(number, low, high),
        ],
      SpanHint(:final lines) => [
          for (final line in lines) _spanLine(l10n, line),
        ],
      ColumnHint(:final columns) => [
          l10n.hintColumnByColumn,
          for (final step in columns) _step(l10n, step, false),
        ],
      TimesHint(:final factor, :final columns) => [
          l10n.hintColumnByColumn,
          for (final column in columns)
            '${column.digit} ${l10n.taskTimesSign} $factor'
                '${column.carry == 0 ? '' : ' ${symbolOf(Operation.add)} '
                    '${column.carry}'} = ?',
        ],
      DivisionHint(:final divisor, :final partials) => [
          l10n.hintDivisionSteps,
          // The question in full once, then only what changes.
          l10n.hintHowOften(divisor, partials.first),
          for (final partial in partials.skip(1))
            l10n.hintHowOftenNext(partial),
        ],
      MoneyConvertHint(:final steps) => [
          '${l10n.moneyCoinEuros(1)} = ${l10n.moneyCoinCents(100)}',
          for (final step in steps) _step(l10n, step, false),
          if (steps.isEmpty)
            l10n.hintConvertSplit(
              l10n.moneyCoinCents(100),
              l10n.moneyCoinCents(task.a),
              l10n.moneyUnitWhole,
              l10n.moneyUnitSmall,
            ),
        ],
      FillHint(:final given, :final via, :final target) => [
          '${formatMoney(l10n, given)} + ${formatMoney(l10n, via - given)} = '
              '${formatMoney(l10n, via)}',
          '${formatMoney(l10n, via)} + ? = ${formatMoney(l10n, target)}',
        ],
      ShoppingHint(:final lines) => [
          // "1 · 35 ct = 35 ct" only takes room from the price list.
          for (final line in lines.where((line) => line.quantity > 1))
            '${line.quantity} ${l10n.taskTimesSign} '
                '${formatShortMoney(l10n, line.price)} = '
                '${formatShortMoney(l10n, line.quantity * line.price)}',
          '${[
            for (final line in lines)
              formatShortMoney(l10n, line.quantity * line.price),
          ].join(' + ')} = ?',
        ],
      ConvertHint(:final pair, :final steps) => [
          '1 ${pair.big} = ${pair.factor} ${pair.small}',
          for (final step in steps) _step(l10n, step, false),
          if (steps.isEmpty)
            l10n.hintConvertSplit(
              '${pair.factor} ${pair.small}',
              '${task.smallAmount} ${pair.small}',
              pair.big,
              pair.small,
            ),
        ],
    };

String _spanLine(AppLocalizations l10n, SpanLine line) => switch (line) {
      BetweenLine(:final from, :final to, :final minutes) =>
        '${formatDigitalTime(from)} → ${formatDigitalTime(to)}: '
            '${minutes == null ? '?' : formatSpan(l10n, minutes)}',
      MinutesLine(:final first, :final second, :final op) =>
        '${formatSpan(l10n, first)} ${symbolOf(op)} '
            '${formatSpan(l10n, second)} = ?',
      AfterLine(:final from, :final minutes, :final end) =>
        '${formatDigitalTime(from)} + ${formatSpan(l10n, minutes)} = '
            '${end == null ? '?' : formatDigitalTime(end)}',
    };

String _step(AppLocalizations l10n, HintStep step, bool money,
    {bool units = false}) {
  String value(int? n) => n == null
      ? '?'
      : money
          ? formatMoney(l10n, n)
          : units
              ? l10n.moneyCoinEuros(n)
              : '$n';
  final sign =
      step.op == Operation.mul ? l10n.taskTimesSign : symbolOf(step.op);
  return '${step.operands.map(value).join(' $sign ')} = ${value(step.result)}';
}

String _advice(AppLocalizations l10n, Task task, HintAdvice advice) =>
    switch (advice) {
      HintAdvice.countOn => l10n.hintCountOn,
      HintAdvice.countBack => l10n.hintCountBack,
      HintAdvice.takeAll => l10n.hintTakeAll,
      HintAdvice.timesOne => l10n.hintTimesOne,
      HintAdvice.remainder => l10n.hintRemainder(task.b, task.a),
      HintAdvice.countPictures => l10n.hintCountPictures,
      HintAdvice.readClock => l10n.hintReadClock,
      HintAdvice.readClock24 => l10n.hintReadClock24,
      HintAdvice.sayClock => l10n.hintSayClock,
      HintAdvice.biggestPiece => l10n.hintBiggestPiece,
    };

/// The answer of [task], shown so that it can be typed in: the whole
/// calculation where that shows it, otherwise what has to be entered.
///
/// Not [renderTask] across the board: for several forms that renders the
/// question, not the answer.
String taskSolution(AppLocalizations l10n, Task task, ClockSpeech speech) =>
    switch (task.form) {
      TaskForm.result ||
      TaskForm.gap ||
      TaskForm.chain ||
      TaskForm.partner ||
      TaskForm.rounding ||
      TaskForm.estimate ||
      TaskForm.column =>
        renderTask(l10n, task, '${task.expected}'),
      TaskForm.spanMinutes ||
      TaskForm.spanHours ||
      TaskForm.spanEnd ||
      TaskForm.convert =>
        renderTask(l10n, task, '${task.expected}',
            '${task.expectedSecond ?? ''}'),
      TaskForm.remainder ||
      TaskForm.writtenMulDiv =>
        renderTask(l10n, task, '${task.result}', '${task.remainder}'),
      TaskForm.money => renderTask(l10n, task, formatMoney(l10n, task.result)),
      TaskForm.clock => renderTask(l10n, task, ''),
      TaskForm.clockPhrase => spokenTime(l10n, task, speech: speech),
      TaskForm.moneyCompose => [
          for (final piece in greedyPieces(task.a, currencyOf(l10n)))
            formatPiece(l10n, piece),
        ].join(' + '),
      TaskForm.moneyCount ||
      TaskForm.moneyWhole ||
      TaskForm.moneyConvert ||
      TaskForm.moneyFill ||
      TaskForm.moneyEstimate ||
      TaskForm.shopping ||
      TaskForm.priceList =>
        renderTask(l10n, task, '${task.expected}',
            '${task.expectedSecond ?? ''}'),
      TaskForm.change => formatMoney(l10n, task.result),
      TaskForm.quantity ||
      TaskForm.dice ||
      TaskForm.compare ||
      TaskForm.sequence ||
      TaskForm.quantityAdd ||
      TaskForm.placeValue =>
        '${task.expected}',
    };

/// Task and solution in one line, for a screen where the task itself is no
/// longer to be seen.
String taskWithSolution(
  AppLocalizations l10n,
  Task task,
  ClockSpeech speech,
) {
  final solution = taskSolution(l10n, task, speech);
  return switch (task.form) {
    TaskForm.result ||
    TaskForm.gap ||
    TaskForm.chain ||
    TaskForm.partner ||
    TaskForm.remainder ||
    TaskForm.money ||
    TaskForm.clock ||
    TaskForm.rounding ||
    TaskForm.estimate ||
    TaskForm.spanMinutes ||
    TaskForm.spanHours ||
    TaskForm.spanEnd ||
    TaskForm.convert ||
    TaskForm.column ||
    TaskForm.writtenMulDiv ||
    TaskForm.moneyCount ||
    TaskForm.moneyWhole ||
    TaskForm.moneyConvert ||
    TaskForm.moneyFill ||
    TaskForm.moneyEstimate ||
    TaskForm.shopping ||
    TaskForm.priceList =>
      solution,
    TaskForm.clockPhrase =>
      '${l10n.taskRenderClock(task.a, '${task.b}'.padLeft(2, '0'))} → $solution',
    TaskForm.moneyCompose => '${formatMoney(l10n, task.a)} = $solution',
    TaskForm.change => '${renderTask(l10n, task, '')} → $solution',
    TaskForm.compare => '${renderTask(l10n, task, '')} → $solution',
    TaskForm.sequence => '${task.sequenceNumbers.join(' ')} $solution',
    TaskForm.quantity ||
    TaskForm.dice ||
    TaskForm.quantityAdd =>
      '${renderTask(l10n, task, '')} = $solution',
    TaskForm.placeValue => renderTask(l10n, task, solution),
  };
}
