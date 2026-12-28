/// The words of a task: its question, the labels between the answer boxes,
/// the parts of a place-value task and the spoken time. The domain
/// (`domain/task.dart`) keeps the numbers and the symbols (`+ − · :`); where a
/// word or a money format is needed, it is added here.
library;

import '../domain/clock_speech.dart';
import '../domain/lesson.dart';
import '../domain/money.dart';
import '../domain/task.dart';
import 'formatters.dart';
import 'l10n.dart';

/// Spoken form of the task, shown above it for the forms that are not
/// written as an equation. Null when the task speaks for itself.
String? taskQuestion(AppLocalizations l10n, Task task) => switch (task.form) {
      TaskForm.partner => l10n.taskQuestionPartner(task.a),
      TaskForm.clock => l10n.taskQuestionClock,
      TaskForm.clockPhrase => l10n.taskQuestionClockPhrase,
      TaskForm.moneyCompose =>
        l10n.taskQuestionMoneyCompose(formatMoney(l10n, task.a)),
      TaskForm.moneyCount => task.countKind == CountKind.cents
          ? l10n.taskQuestionCountCents
          : l10n.taskQuestionCountMoney,
      TaskForm.moneyConvert => task.op == Operation.mul
          ? l10n.taskQuestionInCents
          : l10n.taskQuestionInEuros,
      TaskForm.moneyFill => l10n.taskQuestionFill,
      TaskForm.moneyEstimate => l10n.taskQuestionEstimateMoney,
      TaskForm.shopping || TaskForm.priceList => l10n.taskQuestionShopping,
      // The price and what is handed over are both in the question, so
      // nothing is written as an equation: at the till nobody writes one.
      TaskForm.change => l10n.taskQuestionChange(
          formatMoney(l10n, task.b), formatMoney(l10n, task.a)),
      TaskForm.quantity => l10n.taskQuestionQuantity,
      TaskForm.dice => task.b == 0
          ? l10n.taskQuestionDiceOne
          : l10n.taskQuestionDiceTwo,
      // With a keypad the answer is a number, so the question has to say
      // which number - "wo sind mehr" alone would ask for a pointing finger.
      TaskForm.compare => l10n.taskQuestionCompare,
      TaskForm.sequence => l10n.taskQuestionSequence,
      TaskForm.quantityAdd => l10n.taskQuestionQuantityAdd,
      TaskForm.placeValue => l10n.taskQuestionPlaceValue,
      TaskForm.rounding => task.place == 10
          ? l10n.taskQuestionRoundTens
          : l10n.taskQuestionRoundHundreds,
      TaskForm.estimate => task.place == 10
          ? l10n.taskQuestionEstimateTens
          : l10n.taskQuestionEstimateHundreds,
      TaskForm.spanMinutes => l10n.taskQuestionSpanMinutes,
      TaskForm.spanHours => l10n.taskQuestionSpanHours,
      TaskForm.spanEnd => l10n.taskQuestionSpanEnd,
      _ => null,
    };

/// What a time-span task says, written large between the question and the
/// boxes. Null for every other form.
String? taskStatement(AppLocalizations l10n, Task task) => switch (task.form) {
      TaskForm.spanMinutes || TaskForm.spanHours => l10n.taskSpanFromTo(
          formatDigitalTime(task.a),
          formatDigitalTime(task.spanEndMinute),
        ),
      TaskForm.spanEnd =>
        '${l10n.taskSpanStart(formatDigitalTime(task.a))}\n'
            '${l10n.taskSpanDuration(formatSpan(l10n, task.b))}',
      TaskForm.moneyFill =>
        '${formatMoney(l10n, task.a)} + ? = ${formatMoney(l10n, task.b)}',
      _ => null,
    };

/// Which place a rounding or estimating task means, for the places where its
/// question is not to be seen - the answer depends on it.
String placeNote(AppLocalizations l10n, Task task) =>
    task.place == 10 ? l10n.taskNoteTens : l10n.taskNoteHundreds;

/// Whether amounts are written with the currency sign in front: `$2.50`.
bool _signLeads(AppLocalizations l10n) => currencyOf(l10n) == Currency.usDollar;

/// Forms whose answer is an amount of money, in one box or two.
bool _isMoneyAnswer(Task task) => switch (task.form) {
      TaskForm.money ||
      TaskForm.change ||
      TaskForm.moneyCount ||
      TaskForm.moneyWhole ||
      TaskForm.moneyConvert ||
      TaskForm.moneyFill ||
      TaskForm.moneyEstimate ||
      TaskForm.shopping ||
      TaskForm.priceList =>
        true,
      _ => false,
    };

/// Whether the single box of a money task takes cents rather than units.
bool _asksCents(Task task) =>
    (task.form == TaskForm.moneyCount && task.countKind == CountKind.cents) ||
    (task.form == TaskForm.moneyConvert && task.op == Operation.mul);

/// Text left of the first box: the currency sign where it leads.
String taskLead(AppLocalizations l10n, Task task) =>
    _isMoneyAnswer(task) && _signLeads(l10n) && !_asksCents(task)
        ? l10n.moneyAmount('').trim()
        : '';

/// Text right of a single box: the unit, or whatever follows in the task.
String taskSuffix(AppLocalizations l10n, Task task) {
  if (!_isMoneyAnswer(task) || task.asksUnitsAndCents) return task.suffix;
  if (_asksCents(task)) return l10n.taskUnitCents;
  return _signLeads(l10n) ? '' : l10n.taskLabelEuro;
}

/// Label between the two boxes, for the forms that have two. For money in
/// dollars it is the decimal point.
String taskSecondLabel(AppLocalizations l10n, Task task) => switch (task.form) {
      TaskForm.remainder ||
      TaskForm.writtenMulDiv =>
        l10n.taskLabelRemainder,
      _ when _isMoneyAnswer(task) => l10n.taskLabelEuro,
      TaskForm.clock || TaskForm.spanEnd => l10n.taskLabelClock,
      // Unit symbols, the same in every language.
      TaskForm.spanHours => 'h',
      TaskForm.convert => task.unitPair.big,
      _ => '',
    };

/// Unit after the second box, where there is one.
String taskSecondUnit(AppLocalizations l10n, Task task) => switch (task.form) {
      _ when _isMoneyAnswer(task) =>
        _signLeads(l10n) ? '' : l10n.taskUnitCents,
      TaskForm.spanHours => 'min',
      TaskForm.convert => task.unitPair.small,
      _ => '',
    };

/// The named places as text, smallest first: "5 Einer", "12 Zehner", …
///
/// One per line on screen. Written as a single line they run off the edge
/// at the size the practice screen uses.
List<String> placeParts(AppLocalizations l10n, Task task) {
  final names = [
    l10n.placeOnes,
    l10n.placeTens,
    l10n.placeHundreds,
    l10n.placeThousands,
  ];
  return [
    for (final (index, count) in task.places.indexed)
      if (count > 0) names[index](count)
  ];
}

/// Text shown left of the input box. The domain's [Task.prefix] for every
/// form that is only numbers and symbols; the two that carry words or a
/// price are written here.
String taskPrefix(AppLocalizations l10n, Task task) => switch (task.form) {
      TaskForm.money =>
        '${formatMoney(l10n, task.a)} ${task.opSymbol} '
            '${formatMoney(l10n, task.b)} =',
      TaskForm.moneyWhole =>
        '${formatShortMoney(l10n, task.a)} ${task.opSymbol} '
            '${formatShortMoney(l10n, task.b)} =',
      TaskForm.moneyEstimate =>
        '${formatMoney(l10n, task.a)} ${task.opSymbol} '
            '${formatMoney(l10n, task.b)} ≈',
      TaskForm.moneyConvert => task.op == Operation.mul
          ? '${formatMoney(l10n, task.a)} ='
          : '${l10n.moneyCoinCents(task.a)} =',
      // The parts themselves, smallest first, as they were dictated.
      TaskForm.placeValue => placeParts(l10n, task).join(', '),
      TaskForm.convert => task.op == Operation.mul
          ? '${formatQuantity(task.unitPair, task.a, task.b)} ='
          : '${task.smallAmount} ${task.unitPair.small} =',
      // The domain writes the German dot; how a multiplication is written
      // belongs to the language (French schools write a cross).
      _ => task.prefix
          .replaceAll(symbolOf(Operation.mul), l10n.taskTimesSign),
    };

/// The word for the part of the day under a 24-hour clock.
String dayPartName(AppLocalizations l10n, DayPart part) => switch (part) {
      DayPart.morning => l10n.dayPartMorning,
      DayPart.noon => l10n.dayPartNoon,
      DayPart.afternoon => l10n.dayPartAfternoon,
      DayPart.evening => l10n.dayPartEvening,
    };

/// The eleven spoken forms of a time, in five-minute steps, in the order of
/// their index (index 0 is `:05`).
///
/// The full hour is deliberately missing. "3 Uhr" puts the hour first and
/// every other reading puts it last in German, and a box that swaps places
/// with its neighbour depending on the answer would be a puzzle of its own.
/// Full hours are practised in the three lessons that ask for the digits.
List<String> clockPhraseLabels(AppLocalizations l10n) => [
      l10n.clockPhrase05,
      l10n.clockPhrase10,
      l10n.clockPhrase15,
      l10n.clockPhrase20,
      l10n.clockPhrase25,
      l10n.clockPhrase30,
      l10n.clockPhrase35,
      l10n.clockPhrase40,
      l10n.clockPhrase45,
      l10n.clockPhrase50,
      l10n.clockPhrase55,
    ];

/// The whole spoken form, for the review list and the lesson tile. Without
/// an explicit [speech] it follows the language of [l10n], so a sample on a
/// tile is as right in English as in German.
String spokenTime(AppLocalizations l10n, Task task, {ClockSpeech? speech}) =>
    l10n.clockSpokenTime(
      clockPhraseLabels(l10n)[task.expected],
      task.namedHourIn(speech ?? ClockSpeech.forLanguage(l10n.localeName)),
    );

/// One-line rendering of [task] with [answer] placed in the box, and
/// [secondAnswer] in the second one where there is one.
String renderTask(AppLocalizations l10n, Task task, String answer,
    [String secondAnswer = '?', ClockSpeech? speech]) {
  final prefix = taskPrefix(l10n, task);
  final suffix = task.suffix;
  final (a, b) = (task.a, task.b);
  return switch (task.form) {
    TaskForm.result => '$prefix $answer',
    TaskForm.placeValue => '$prefix = $answer',
    TaskForm.gap => '$prefix $answer $suffix',
    TaskForm.partner => '$a ♥ $answer',
    TaskForm.remainder =>
      l10n.taskRenderRemainder(prefix, answer, secondAnswer),
    TaskForm.money => '$prefix $answer',
    // A sample time says more about the lesson than a placeholder.
    TaskForm.clock =>
      l10n.taskRenderClock(a, b.toString().padLeft(2, '0')),
    TaskForm.clockPhrase => spokenTime(l10n, task, speech: speech),
    TaskForm.moneyCompose => formatMoney(l10n, a),
    TaskForm.change => l10n.taskRenderChange(
        formatMoney(l10n, b), formatMoney(l10n, a)),
    TaskForm.moneyCount =>
      '${[
        for (final piece in pileOf(l10n, task)) formatPiece(l10n, piece),
      ].join(' + ')} = ${moneyText(l10n, task, answer, secondAnswer)}',
    TaskForm.moneyWhole || TaskForm.moneyConvert =>
      '$prefix ${moneyText(l10n, task, answer, secondAnswer)}',
    TaskForm.moneyEstimate =>
      '$prefix ${moneyText(l10n, task, answer, secondAnswer)} '
          '(${l10n.taskNoteEuros})',
    TaskForm.moneyFill => '${formatMoney(l10n, a)} + '
        '${moneyText(l10n, task, answer, secondAnswer)} = '
        '${formatMoney(l10n, b)}',
    TaskForm.shopping || TaskForm.priceList =>
      '${shoppingLines(l10n, task).join(' + ')} = '
          '${moneyText(l10n, task, answer, secondAnswer)}',
    TaskForm.quantity => pictureFor(a, b) * a,
    // "Würfel 2" told nobody anything; the pips are what is on screen.
    TaskForm.dice =>
      b == 0 ? l10n.taskRenderDiceOne(a) : l10n.taskRenderDiceTwo(a, b),
    TaskForm.compare => '${pictureFor(a, b) * a}  ·  ${pictureFor(a, b) * b}',
    TaskForm.sequence => '${task.sequenceNumbers.join(' ')} ?',
    TaskForm.quantityAdd => '${task.picture * a} + ${task.picture * b}',
    TaskForm.chain || TaskForm.column => '$prefix $answer',
    TaskForm.writtenMulDiv => task.expectedSecond == null
        ? '$prefix $answer'
        : l10n.taskRenderRemainder(prefix, answer, secondAnswer),
    TaskForm.rounding ||
    TaskForm.estimate =>
      '$prefix $answer (${placeNote(l10n, task)})',
    TaskForm.spanMinutes => '${_fromTo(task)} = $answer min',
    TaskForm.spanHours =>
      '${_fromTo(task)} = $answer h $secondAnswer min',
    TaskForm.spanEnd =>
      '${formatDigitalTime(task.a)} + ${formatSpan(l10n, task.b)} = '
          '$answer:${secondAnswer.padLeft(secondAnswer == '?' ? 1 : 2, '0')}',
    TaskForm.convert => task.expectedSecond == null
        ? '$prefix $answer ${task.suffix}'
        : '$prefix $answer ${task.unitPair.big} '
            '$secondAnswer ${task.unitPair.small}',
  };
}

/// The pile of a counting task in the money of the language, biggest first.
List<int> pileOf(AppLocalizations l10n, Task task) =>
    countPile(task.countKind, task.a, task.b, currencyOf(l10n));

/// What was typed as a written amount; a question mark while nothing is.
String moneyText(
  AppLocalizations l10n,
  Task task,
  String answer,
  String secondAnswer,
) {
  final open = answer == '?';
  if (task.asksUnitsAndCents) {
    return open
        ? answer
        : formatMoney(
            l10n, int.parse(answer) * 100 + int.parse(secondAnswer));
  }
  if (_asksCents(task)) {
    return open
        ? '? ${l10n.taskUnitCents}'
        : l10n.moneyCoinCents(int.parse(answer));
  }
  return open
      ? l10n.moneyAmount('?')
      : l10n.moneyCoinEuros(int.parse(answer));
}

/// The shopping list with its prices: `2 × 🍎 (1 €)`.
List<String> shoppingLines(AppLocalizations l10n, Task task) => [
      for (final line in task.purchases)
        '${line.quantity} × ${line.item.emoji} (${formatShortMoney(l10n,
            line.price(whole: task.form == TaskForm.shopping))})',
    ];

/// What a thing at the bazaar is called.
String shopItemName(AppLocalizations l10n, ShopItem item) =>
    switch (item.code) {
      1 => l10n.shopApple,
      2 => l10n.shopBanana,
      3 => l10n.shopCookie,
      4 => l10n.shopDonut,
      5 => l10n.shopFlower,
      6 => l10n.shopPencil,
      7 => l10n.shopBalloon,
      8 => l10n.shopDice,
      9 => l10n.shopBook,
      10 => l10n.shopBall,
      11 => l10n.shopPaints,
      _ => l10n.shopCar,
    };

String _fromTo(Task task) =>
    '${formatDigitalTime(task.a)} → ${formatDigitalTime(task.spanEndMinute)}';

/// What a task looks like with nothing entered yet - the way a lesson tile
/// and the start dialog show an example.
String taskExample(AppLocalizations l10n, Task task) =>
    renderTask(l10n, task, '?');
