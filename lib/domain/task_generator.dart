/// Deterministic task generation for a lesson. No Flutter dependency.
library;

import 'dart:math';

import 'clock_speech.dart';
import 'lesson.dart';
import 'money.dart';
import 'task.dart';

/// Maximum share of tasks that may contain an "easy" operand - a multiple of
/// ten, or a 1. Neither is excluded: `40 + 30` and `7 + 1` are real tasks, and
/// adding or taking away one is a fact worth knowing. But in a small number
/// range they crowd out everything else if left unchecked, and a lesson turns
/// into a plus-one drill.
const double _maxEasyShare = 0.2;

bool _isEasy(LessonSpec lesson, Task task) {
  // A lesson made of whole thousands consists of nothing but round numbers.
  // Capping them would leave it with no tasks at all - the same reasoning as
  // in the 10er-Reihe, where every task contains a ten.
  if (lesson.roundTo > 0) return false;
  // The rule only fits the number ranges from 20 upwards, where "47 + 1" is a
  // freebie next to "47 + 38". Up to 10, 1 and 10 are two of eleven numbers.
  // In the 10er-Reihe every single task contains a ten, and a division by ten
  // is simply one of the divisors - capping those would gut the lessons.
  switch (lesson.group) {
    case LessonGroup.upTo10:
    case LessonGroup.timesTables:
    case LessonGroup.reverseTimesTables:
    case LessonGroup.timesAndDivision:
    case LessonGroup.everyday:
    case LessonGroup.money:
    case LessonGroup.firstSteps:
    case LessonGroup.rounding:
    case LessonGroup.measures:
    // A round ten in a column is one more digit to handle, not a shortcut,
    // and multiples of a hundred are never drawn.
    case LessonGroup.written:
    case LessonGroup.writtenMulDiv:
      return false;
    case LessonGroup.upTo20:
    case LessonGroup.upTo100:
    case LessonGroup.upTo1000:
    case LessonGroup.withThousands:
      return task.a % 10 == 0 ||
          task.b % 10 == 0 ||
          task.a == 1 ||
          task.b == 1;
  }
}

/// Attempts spent per task before constraints are relaxed. Relaxing keeps the
/// generator from looping forever when a lesson has few valid combinations.
const int _attemptsBeforeRelaxingEasyCap = 150;
const int _attemptsBeforeRelaxingRepeats = 250;
const int _attemptsBeforeRelaxingWindow = 350;
const int _maxAttempts = 400;

/// Share of a run made up of calculations the child struggled with before.
/// A quarter is enough to make a difference without turning practice into a
/// wall of the hardest things they know.
const double _reviewShare = 0.25;

/// How many tasks must pass before a calculation may come round again.
///
/// Up to 20 there simply are not 50 different tasks with a Zehnerübergang, so
/// demanding global uniqueness would be a promise the number range cannot
/// keep. Spacing repeats out is the honest rule, and it is the better one for
/// drilling anyway.
const int _repeatWindow = 8;

/// Generates [count] tasks for [lesson], reproducibly from [seed].
///
/// The same (lesson, count, seed) triple always yields the same list, which is
/// what makes a finished session replayable and comparable.
/// [review] holds calculations this child was slow or wrong on before. A
/// quarter of the run is drawn from it, scattered over the whole run rather
/// than bunched at the start.
List<Task> generateTasks({
  required LessonSpec lesson,
  required int count,
  required int seed,
  List<Task> review = const [],
  Currency currency = Currency.euro,
}) {
  assert(count > 0);
  final random = Random(seed);

  if (lesson.fixedSum != null) {
    return _generateFixedSumTasks(lesson, count, random, review);
  }
  if (lesson.form == TaskForm.clockPhrase) {
    return _generateClockPhraseTasks(count, random, review);
  }
  if (lesson.squares) {
    return _generateSquareTasks(count, random, review);
  }

  final operations = _operationSequence(lesson, count, random);

  // Pick the review tasks and their slots up front. Their keys go into `seen`
  // straight away so the ordinary sampling never draws the same calculation
  // just before one of them comes round.
  final reviewPool = [...review]..shuffle(random);
  final reviewCount =
      min(reviewPool.length, max(1, (count * _reviewShare).round()));
  final reviewTasks = reviewPool.take(reviewCount).toList();
  final reviewSlots = <int, Task>{};
  for (final task in reviewTasks) {
    var slot = random.nextInt(count);
    while (reviewSlots.containsKey(slot)) {
      slot = (slot + 1) % count;
    }
    reviewSlots[slot] = task;
  }

  final tasks = <Task>[];
  final seen = {for (final task in reviewTasks) task.key};
  final recent = <String>[];
  final easyBudget = max(1, (count * _maxEasyShare).floor());
  var easyUsed = 0;

  for (var i = 0; i < count; i++) {
    final review = reviewSlots[i];
    if (review != null) {
      recent.add(review.key);
      if (recent.length > _repeatWindow) recent.removeAt(0);
      tasks.add(review);
      continue;
    }

    final op = operations[i];
    Task? picked;

    for (var attempt = 0; attempt < _maxAttempts; attempt++) {
      final candidate = _sample(lesson, op, random, currency);
      if (candidate == null) continue;

      // Never the same task twice in a row - whatever else gets relaxed.
      // With a pool of six faces the spacing rules have to give way, but an
      // immediate repeat reads as a glitch rather than as practice.
      if (tasks.isNotEmpty && candidate.key == tasks.last.key) continue;

      // Preferred: a calculation that has not come up at all. Once the range
      // is exhausted, at least keep it out of the last few tasks.
      if (attempt < _attemptsBeforeRelaxingRepeats &&
          seen.contains(candidate.key)) {
        continue;
      }
      if (attempt < _attemptsBeforeRelaxingWindow &&
          recent.contains(candidate.key)) {
        continue;
      }

      final easy = _isEasy(lesson, candidate);
      final capLifted = attempt >= _attemptsBeforeRelaxingEasyCap;
      if (easy && !capLifted && easyUsed >= easyBudget) continue;

      picked = candidate;
      if (easy) easyUsed++;
      break;
    }

    // Last resort: accept any valid task. Only reachable if even the relaxed
    // rules found nothing in 400 draws.
    picked ??= _sampleUntilValid(
      lesson,
      op,
      random,
      currency,
      avoid: tasks.isEmpty ? null : tasks.last.key,
    );

    seen.add(picked.key);
    recent.add(picked.key);
    if (recent.length > _repeatWindow) recent.removeAt(0);
    tasks.add(picked);
  }

  return List.unmodifiable(tasks);
}

/// Drill for a lesson with a [LessonSpec.fixedSum]: the pool is just ten
/// pairs, so the tasks are shuffled blocks of the complete pool instead of
/// independent random draws. Every pair then comes up equally often, in a
/// different order each round, and never twice in a row.
///
/// The first operand runs 0..sum, so every pair is asked in both directions:
/// from 3 to 7 just as much as from 7 to 3, and 0 and 10 are included.
List<Task> _generateFixedSumTasks(
  LessonSpec lesson,
  int count,
  Random random,
  List<Task> review,
) {
  final sum = lesson.fixedSum!;
  final pool = [
    for (var a = 0; a <= sum; a++)
      Task(a: a, b: sum - a, op: Operation.add, form: lesson.form),
  ];

  final hard = review.map((task) => task.key).toSet();

  final tasks = <Task>[];
  while (tasks.length < count) {
    final block = [...pool]..shuffle(random);
    // What went badly last time goes to the front of the first pass. A run
    // shorter than the pool would otherwise drop pairs at random, and the
    // hard one is exactly the one that must not be dropped.
    if (tasks.isEmpty && hard.isNotEmpty) {
      _hardestFirst(block, (task) => hard.contains(task.key));
    }
    // Avoid a repeat across the seam between two blocks.
    if (tasks.isNotEmpty && block.first == tasks.last && block.length > 1) {
      final other = 1 + random.nextInt(block.length - 1);
      final first = block[0];
      block[0] = block[other];
      block[other] = first;
    }
    tasks.addAll(block);
  }

  return List.unmodifiable(tasks.sublist(0, count));
}

/// Drill for "Uhrzeit sagen": the pool is the eleven spoken forms, so they
/// are worked through in shuffled blocks rather than drawn independently.
///
/// Free draws left about four of the eleven untouched in a ten-task run while
/// repeating another one up to six times - and the eleven forms are the
/// entire point of the lesson. The hour stays random: it is the same skill
/// whichever hour it is asked about, and drilling 11 x 12 combinations would
/// take an afternoon.
List<Task> _generateClockPhraseTasks(
  int count,
  Random random,
  List<Task> review,
) {
  // A reviewed task names a spoken form; which hour it was asked about does
  // not matter, because the form is what was hard.
  final hard = {
    for (final task in review)
      if (task.form == TaskForm.clockPhrase) task.expected,
  };

  final tasks = <Task>[];
  final recent = <String>[];
  var lastPhrase = -1;

  while (tasks.length < count) {
    final block = [for (var i = 0; i < clockPhraseCount; i++) i]
      ..shuffle(random);
    // Ten of eleven forms fit in a ten-task run; without this the missing
    // one could be exactly the one the child keeps getting wrong.
    if (tasks.isEmpty && hard.isNotEmpty) {
      _hardestFirst(block, hard.contains);
    }
    // Avoid the same form twice across the seam between two blocks.
    if (block.first == lastPhrase && block.length > 1) {
      final other = 1 + random.nextInt(block.length - 1);
      final first = block[0];
      block[0] = block[other];
      block[other] = first;
    }
    for (final phrase in block) {
      // The form is fixed by the drill, the hour is free - but not free to
      // reproduce a time that was just on screen, so it is drawn again if it
      // would. Eleven forms and twelve hours leave plenty of room.
      Task task;
      var attempts = 0;
      do {
        task = Task(
          a: _between(random, 1, 12),
          b: (phrase + 1) * 5,
          op: Operation.add,
          form: TaskForm.clockPhrase,
        );
        attempts++;
      } while (recent.contains(task.key) && attempts < 20);

      tasks.add(task);
      recent.add(task.key);
      if (recent.length > _repeatWindow) recent.removeAt(0);
    }
    lastPhrase = block.last;
  }

  return List.unmodifiable(tasks.sublist(0, count));
}

/// Drill for the square numbers: `2 · 2` to `20 · 20` in shuffled blocks, so
/// nothing comes a second time before all nineteen have been asked.
List<Task> _generateSquareTasks(
  int count,
  Random random,
  List<Task> review,
) {
  final hard = {
    for (final task in review)
      if (task.op == Operation.mul && task.a == task.b) task.a,
  };

  final tasks = <Task>[];
  while (tasks.length < count) {
    final block = [for (var n = 2; n <= 20; n++) n]..shuffle(random);
    if (tasks.isEmpty && hard.isNotEmpty) {
      _hardestFirst(block, hard.contains);
    }
    // Across the seam between two blocks, keep what was just asked out of
    // the first places of the next one - the usual spacing of repeats.
    for (var i = 0; i < _repeatWindow && tasks.isNotEmpty; i++) {
      final recent = {
        for (final task in tasks.skip(max(0, tasks.length - _repeatWindow + i)))
          task.a,
      };
      final free = block.indexWhere((n) => !recent.contains(n), i);
      final other = block[i];
      block[i] = block[free];
      block[free] = other;
    }
    for (final n in block) {
      tasks.add(Task(a: n, b: n, op: Operation.mul, form: TaskForm.result));
    }
  }

  return List.unmodifiable(tasks.sublist(0, count));
}

/// Moves everything [isHard] matches to the front of [block], keeping the
/// shuffled order inside each half.
///
/// Used by the two pool drills. They cover their whole pool eventually, so
/// this changes nothing over a long run - it only decides what a run too
/// short for the pool gets to see.
void _hardestFirst<T>(List<T> block, bool Function(T) isHard) {
  final hard = block.where(isHard).toList();
  if (hard.isEmpty || hard.length == block.length) return;
  final rest = block.where((item) => !isHard(item)).toList();
  block
    ..clear()
    ..addAll(hard)
    ..addAll(rest);
}

/// For a mixed lesson: a balanced, shuffled sequence of the two operations,
/// so a run never degenerates into ten additions in a row.
List<Operation> _operationSequence(
  LessonSpec lesson,
  int count,
  Random random,
) {
  final (first, second) = switch (lesson.op) {
    ArithmeticOp.add => (Operation.add, null),
    ArithmeticOp.sub => (Operation.sub, null),
    ArithmeticOp.mul => (Operation.mul, null),
    ArithmeticOp.div => (Operation.div, null),
    ArithmeticOp.mixed => (Operation.add, Operation.sub),
    ArithmeticOp.mulDiv => (Operation.mul, Operation.div),
  };
  if (second == null) return List.filled(count, first);

  final firstCount = count ~/ 2 + (count.isOdd && random.nextBool() ? 1 : 0);
  final sequence = <Operation>[
    ...List.filled(firstCount, first),
    ...List.filled(count - firstCount, second),
  ];
  sequence.shuffle(random);
  return sequence;
}

Task _sampleUntilValid(
  LessonSpec lesson,
  Operation op,
  Random random,
  Currency currency, {
  String? avoid,
}) {
  Task? fallback;
  for (var i = 0; i < 10000; i++) {
    final candidate = _sample(lesson, op, random, currency);
    if (candidate == null) continue;
    if (candidate.key != avoid) return candidate;
    fallback ??= candidate;
  }
  // Only when the lesson has literally one possible task.
  if (fallback != null) return fallback;
  throw StateError('No valid task for lesson ${lesson.id}');
}

/// Draws one candidate for the given operation, or null when the draw missed
/// the lesson's constraints (rejection sampling).
Task? _sample(
  LessonSpec lesson,
  Operation op,
  Random random,
  Currency currency,
) {
  // Several forms are told apart by their form, not by their operation:
  // counting apples is not an addition at all.
  switch (lesson.form) {
    case TaskForm.clock:
      return _sampleClock(lesson, random);
    case TaskForm.money:
      return _sampleMoney(lesson, op, random);
    case TaskForm.moneyCompose:
      return _sampleComposeAmount(random, currency);
    case TaskForm.change:
      return _sampleChange(random, currency);
    case TaskForm.moneyCount:
      return _sampleCount(lesson.countKind!, random, currency);
    case TaskForm.moneyWhole:
      return _sampleWholeMoney(op, random);
    case TaskForm.moneyConvert:
      return _sampleMoneyConversion(op, random);
    case TaskForm.moneyFill:
      return _sampleFill(random);
    case TaskForm.moneyEstimate:
      return _sampleMoneyEstimate(op, random);
    case TaskForm.shopping:
    case TaskForm.priceList:
      return _sampleShopping(lesson.form, random);
    case TaskForm.quantity:
      // a is how many, b only picks the picture.
      return Task(
        a: _between(random, 1, 5),
        b: random.nextInt(countingPictures.length),
        op: Operation.add,
        form: TaskForm.quantity,
      );
    case TaskForm.dice:
      // Reading a single die uses the whole die, all six faces. Adding two
      // stays at five each, so the sum never leaves the first ten.
      final single = lesson.id == 'count_dice';
      return Task(
        a: _between(random, 1, single ? 6 : 5),
        b: single ? 0 : _between(random, 1, 5),
        op: Operation.add,
        form: TaskForm.dice,
      );
    case TaskForm.placeValue:
      return _samplePlaceValue(lesson, random);
    case TaskForm.compare:
      final a = _between(random, 1, 5);
      final b = _between(random, 1, 5);
      // Equal heaps have no answer to "where are there more".
      if (a == b) return null;
      return Task(a: a, b: b, op: Operation.add, form: TaskForm.compare);
    case TaskForm.sequence:
      final backwards = random.nextBool();
      return Task(
        a: backwards ? _between(random, 4, 10) : _between(random, 1, 7),
        b: backwards ? 1 : 0,
        op: Operation.add,
        form: TaskForm.sequence,
      );
    case TaskForm.quantityAdd:
      // Two little heaps, together never more than ten.
      final left = _between(random, 1, 5);
      return Task(
        a: left,
        b: _between(random, 1, 10 - left),
        op: Operation.add,
        form: TaskForm.quantityAdd,
      );
    case TaskForm.clockPhrase:
      // Never reached: the spoken times are drilled as a pool, above.
      return null;
    case TaskForm.chain:
      // `op` here is whichever of mul/div the balanced sequence picked for
      // this task - _sampleChain decides where it sits in the term.
      return _sampleChain(op, random);
    case TaskForm.rounding:
      final place = lesson.roundPlace != 0
          ? lesson.roundPlace
          : (random.nextBool() ? 10 : 100);
      return Task(
        a: _numberToRound(random, place, smallest: place == 10 ? 11 : 50),
        b: place,
        op: Operation.add,
        form: TaskForm.rounding,
      );
    case TaskForm.estimate:
      return _sampleEstimate(lesson, op, random);
    case TaskForm.spanMinutes:
    case TaskForm.spanHours:
    case TaskForm.spanEnd:
      return _sampleSpan(lesson.form, random);
    case TaskForm.convert:
      return _sampleConversion(lesson, op, random);
    case TaskForm.column:
      return _sampleColumn(lesson.columnKind!, op, random);
    case TaskForm.writtenMulDiv:
      return _sampleWrittenMulDiv(lesson.mulDivKind!, op, random);
    case TaskForm.result:
    case TaskForm.gap:
    case TaskForm.partner:
    case TaskForm.remainder:
      break;
  }

  return switch (op) {
    Operation.mul => _sampleProduct(lesson, random),
    Operation.div => _sampleQuotient(lesson, random),
    Operation.add || Operation.sub => _sampleSum(lesson, op, random),
  };
}

/// Share of the numbers to round that sit where the rule is put to the test.
const double _borderShare = 0.4;

/// A number to be rounded to [place], between [smallest] and [largest] and
/// never already a multiple of the place.
///
/// The border cases: for tens a ones digit of 4 or 5; for hundreds 45 to 51
/// behind the hundreds - the half itself and its neighbours, plus the numbers
/// like 346 or 448 that only somebody rounding twice gets wrong.
int _numberToRound(
  Random random,
  int place, {
  required int smallest,
  int largest = 999,
}) {
  bool isBorder(int tail) =>
      place == 10 ? tail == 4 || tail == 5 : tail >= 45 && tail <= 51;

  // Only some seventy numbers are border cases for hundreds, so a long run
  // turns more of them away as repeats; aim a little higher to end up at the
  // same share.
  final border = random.nextDouble() <
      (place == 10 ? _borderShare : _borderShare + 0.04);
  while (true) {
    final tail = _between(random, 1, place - 1);
    if (isBorder(tail) != border) continue;
    final n = place * _between(random, 0, largest ~/ place) + tail;
    if (n >= smallest && n <= largest) return n;
  }
}

/// Two numbers to round and then add or subtract.
Task? _sampleEstimate(LessonSpec lesson, Operation op, Random random) {
  final place = lesson.roundPlace;
  int operand() => place == 10
      ? _numberToRound(random, place, smallest: 11, largest: 899)
      : _numberToRound(random, place, smallest: 101, largest: 949);

  final a = operand();
  final b = operand();
  final (ra, rb) = (roundHalfUp(a, place), roundHalfUp(b, place));
  if (op == Operation.add && ra + rb > 1000) return null;
  if (op == Operation.sub && (a <= b || ra <= rb)) return null;
  return Task(a: a, b: b, op: op, c: place, form: TaskForm.estimate);
}

/// The day the time spans stay within.
const int _firstMinute = 6 * 60;
const int _lastMinute = 22 * 60;

/// A start and a duration in five-minute steps. In half of the tasks the
/// minutes run past the full hour.
Task? _sampleSpan(TaskForm form, Random random) {
  final (shortest, longest) = switch (form) {
    TaskForm.spanMinutes => (5, 55),
    TaskForm.spanHours => (65, 355),
    _ => (5, 235),
  };
  final cross = random.nextBool();
  int duration;
  // To cross, the duration needs at least ten minutes beyond whole hours.
  do {
    duration = 5 * _between(random, shortest ~/ 5, longest ~/ 5);
  } while (cross && duration % 60 < 10);

  final rest = duration % 60;
  // Under an hour, a start on the full hour gives the answer away: "from
  // 6:00 to 6:45" only has to be read.
  final fromFullHour = duration > 60;
  final minute = cross
      ? 5 * _between(random, (60 - rest) ~/ 5 + 1, 11)
      : 5 * _between(random, fromFullHour ? 0 : 1, min(11, (60 - rest) ~/ 5));
  final start = 60 * _between(random, _firstMinute ~/ 60, 21) + minute;
  if (start + duration > _lastMinute) return null;
  return Task(a: start, b: duration, op: Operation.add, form: form);
}

/// A length, weight or time to convert. [op] is the direction.
///
/// The trap is a small part that is easy to misplace - a zero in the middle of
/// the amount ("3 m 5 cm" is 305 cm, not 35) or, for time, one-digit minutes
/// or seconds ("1 h 5 min" is 65 min, not 105) - so it is drawn far more often
/// than chance would. Time goes up to six big units only.
Task _sampleConversion(LessonSpec lesson, Operation op, Random random) {
  final pairs = lesson.unitPairs;
  // A single pair takes no draw, so a seed gives the same tasks as before.
  final pair =
      pairs.length == 1 ? pairs.first : pairs[random.nextInt(pairs.length)];
  final roll = random.nextDouble();
  final pure = roll < 0.15;
  final trap = !pure && roll < 0.55;

  final int big;
  final int small;
  if (pair.factor == 10) {
    // Millimetres have one digit; the zero in the middle comes from whole
    // tens of centimetres: 30 cm 5 mm = 305 mm.
    var n = trap ? 10 * _between(random, 1, 3) : _between(random, 1, 30);
    if (!trap && !pure && n % 10 == 0) n--;
    big = n;
    small = pure ? 0 : _between(random, 1, 9);
  } else if (pair.factor == 60) {
    big = _between(random, 1, 6);
    small = pure
        ? 0
        : trap
            ? _between(random, 1, 9)
            : _between(random, 10, 59);
  } else {
    big = _between(random, 1, 9);
    small = pure
        ? 0
        : trap
            ? _between(random, 1, pair.factor ~/ 10 - 1)
            : _between(random, pair.factor ~/ 10, pair.factor - 1);
  }
  return Task(
    a: big,
    b: small,
    op: op,
    c: pair.code,
    form: TaskForm.convert,
  );
}

/// Share of the three-digit written tasks whose second number has two digits
/// only: lining the digits up is part of the skill.
const double _shortOperandShare = 0.2;

/// Share of the tasks with three summands that carry a two somewhere. Drawn
/// freely it would be the exception.
const double _carryTwoShare = 0.35;

/// A number from [min] to [max] that is no multiple of a hundred.
int _columnOperand(Random random, int min, int max) {
  while (true) {
    final n = _between(random, min, max);
    if (n % 100 != 0) return n;
  }
}

Task _columnTask(int a, int b, Operation op, [int? c]) =>
    Task(a: a, b: b, c: c, op: op, form: TaskForm.column);

/// Whether the answer keeps to the columns of the largest number, and a
/// difference is at least ten.
bool _fitsColumns(Task task) => task.op == Operation.add
    ? '${task.result}'.length <= task.columns
    : task.result >= 10;

/// A written calculation. Each draw loops until it fits, with everything that
/// has a share decided up front so that rejection cannot shift it.
Task _sampleColumn(ColumnKind kind, Operation op, Random random) {
  if (kind == ColumnKind.large) return _sampleLargeColumn(op, random);
  final short = random.nextDouble() < _shortOperandShare;
  if (kind == ColumnKind.threeSummands) {
    return _sampleThreeSummands(short, random);
  }
  if (kind == ColumnKind.throughZero) return _sampleThroughZero(short, random);

  while (true) {
    final task = _columnTask(
      _columnOperand(random, 100, 999),
      short
          ? _columnOperand(random, 11, 99)
          : _columnOperand(random, 100, 999),
      op,
    );
    if (!_fitsColumns(task)) continue;
    final carries = task.carries;
    final crossings = carries.where((carry) => carry > 0).length;
    final fits = switch (kind) {
      ColumnKind.plain => crossings == 0,
      ColumnKind.oneCrossing => crossings == 1,
      ColumnKind.twoCrossings =>
        crossings == 2 && carries[0] > 0 && carries[1] > 0,
      _ => true,
    };
    if (fits) return task;
  }
}

Task _sampleThreeSummands(bool short, Random random) {
  final two = random.nextDouble() < _carryTwoShare;
  // Which of the lower two numbers is the short one.
  final shortIndex = short ? 1 + random.nextInt(2) : 0;
  while (true) {
    final numbers = [
      for (var i = 0; i < 3; i++)
        short && i == shortIndex
            ? _columnOperand(random, 11, 99)
            : _columnOperand(random, 100, 799),
    ];
    final task =
        _columnTask(numbers[0], numbers[1], Operation.add, numbers[2]);
    if (!_fitsColumns(task)) continue;
    final carries = task.carries;
    if (carries.every((carry) => carry == 0)) continue;
    if (carries.contains(2) != two) continue;
    return task;
  }
}

/// A zero in the tens above, and ones below that are bigger than the ones
/// above: what is missing has to be fetched past the zero. In a third of the
/// tasks the ones above are zero too, as in 700.
Task _sampleThroughZero(bool short, Random random) {
  final zeroOnes = random.nextInt(3) == 0;
  while (true) {
    final ones = zeroOnes ? 0 : _between(random, 1, 8);
    final a = 100 * _between(random, short ? 1 : 2, 9) + ones;
    final b = short
        ? _columnOperand(random, 11, 99)
        : _columnOperand(random, 100, a - 1);
    if (b % 10 <= ones || a - b < 10) continue;
    return _columnTask(a, b, Operation.sub);
  }
}

/// A four-digit number and one of three or four digits, at least two
/// crossings.
Task _sampleLargeColumn(Operation op, Random random) {
  final (low, high) = random.nextBool() ? (100, 999) : (1000, 9999);
  while (true) {
    final task = _columnTask(
      _columnOperand(random, 1000, 9999),
      _columnOperand(random, low, high),
      op,
    );
    if (!_fitsColumns(task)) continue;
    if (task.carries.where((carry) => carry > 0).length < 2) continue;
    return task;
  }
}

/// Draws of the written number before another single digit is tried.
const _drawsPerDigit = 200;

/// The single digit of a written calculation. Where no digit of a column may
/// reach ten, or every digit has to divide, only the small ones leave a
/// choice of numbers.
int _writtenDigit(MulDivKind kind, Random random) {
  if (kind == MulDivKind.mulPlain || kind == MulDivKind.divPlain) {
    final roll = random.nextDouble();
    return roll < 0.45 ? 2 : (roll < 0.8 ? 3 : 4);
  }
  return _between(random, 2, 9);
}

/// A written multiplication or division. The single digit is drawn first and
/// kept while numbers are tried: drawn together and rejected, the digits that
/// fit most numbers would crowd out the others.
Task _sampleWrittenMulDiv(MulDivKind kind, Operation op, Random random) {
  // Decided up front so that rejection cannot shift the share. A quotient
  // ending in zero means a dividend ending in zero, so that is the rarer one.
  final zeroInTens = random.nextDouble() < 0.7;
  while (true) {
    final b = _writtenDigit(kind, random);
    for (var i = 0; i < _drawsPerDigit; i++) {
      final task = _writtenCandidate(kind, op, b, zeroInTens, random);
      if (task != null) return task;
    }
  }
}

Task? _writtenCandidate(
  MulDivKind kind,
  Operation op,
  int b,
  bool zeroInTens,
  Random random,
) {
  Task task(int a) =>
      Task(a: a, b: b, op: op, form: TaskForm.writtenMulDiv);
  final big = kind == MulDivKind.mulBig || kind == MulDivKind.divBig;
  final (low, high) = big ? (1000, 9999) : (100, 999);

  if (op == Operation.mul) {
    final a = _between(random, low, high);
    if (a % 100 == 0) return null;
    final candidate = task(a);
    final carries = candidate.carries.where((c) => c > 0).length;
    final fits = switch (kind) {
      MulDivKind.mulPlain => carries == 0,
      MulDivKind.mulOne => carries == 1,
      MulDivKind.mulMore || MulDivKind.mulBig => carries >= 2,
      MulDivKind.mulZero => a ~/ 10 % 10 == 0 && candidate.carries[0] > 0,
      _ => true,
    };
    return fits ? candidate : null;
  }

  final rest = kind == MulDivKind.divRest ? _between(random, 1, b - 1) : 0;
  final a = b * _between(random, low ~/ b, high ~/ b) + rest;
  if (a < low || a > high || a % 100 == 0) return null;
  final digits = [for (final d in '$a'.split('')) int.parse(d)];
  final quotient = '${a ~/ b}';
  final candidate = task(a);
  bool leftOnTheWay() {
    final partials = candidate.partialDividends;
    return partials.take(partials.length - 1).any((p) => p % b != 0);
  }

  final fits = switch (kind) {
    MulDivKind.divPlain => digits.every((d) => d != 0 && d % b == 0),
    MulDivKind.divCarry =>
      digits.first >= b && !quotient.contains('0') && leftOnTheWay(),
    MulDivKind.divFirst => digits.first < b && !quotient.contains('0'),
    MulDivKind.divZero => digits.first >= b &&
        (zeroInTens
            ? quotient[1] == '0' && quotient[2] != '0'
            : quotient[1] != '0' && quotient[2] == '0'),
    MulDivKind.divBig => leftOnTheWay(),
    // A quotient ending in 0 would make the last number divided the
    // remainder itself, and the tip names every number divided.
    MulDivKind.divRest => !quotient.endsWith('0'),
    _ => true,
  };
  return fits ? candidate : null;
}

/// A time on the clock face. Hours run 1..12 as they are read aloud, minutes
/// in the steps this lesson practises.
///
/// A 24-hour lesson starts at six in the morning and runs to eleven at night:
/// those are the hours a child has a name for. Half of them are past noon, so
/// converting is the rule rather than the exception.
/// How likely each place is to be named at all, ones first.
///
/// Downwards on purpose: a task naming thousands is the exception, and one
/// that names nothing but ones is not much of a task.
const _placePresence = [0.9, 0.85, 0.6, 0.3];

/// Draws a place-value task: so many ones, so many tens, and so on.
///
/// The counts run past nine - "12 Zehner" is the whole idea - but large ones
/// stay rare. Four big counts at once would turn a question about places
/// into a column addition, and the places are what is being drilled.
///
/// How far it goes comes from the lesson's range: below a hundred there are
/// two places to name, below ten thousand there are four. The answer never
/// leaves the range the group is named after.
///
/// Returns null when the draw missed: fewer than two places named, or an
/// answer too big for the range.
Task? _samplePlaceValue(LessonSpec lesson, Random random) {
  final (highest, biggest) = switch (lesson.group) {
    // Ones and tens, and the answer stays two-digit.
    LessonGroup.upTo100 => (1, 99),
    // Thousands belong to the group that has thousands in it.
    LessonGroup.withThousands => (3, 9999),
    // Up to hundreds, and the answer stays inside the range the group is
    // named after.
    _ => (2, 999),
  };

  int drawCount(int place) {
    // The top place is capped so the answer cannot leave the range at all:
    // ten tens are already a hundred, ten thousands already ten thousand.
    if (place == highest) return _between(random, 1, 9);
    final roll = random.nextDouble();
    if (roll < 0.7) return _between(random, 1, 9);
    if (roll < 0.93) return _between(random, 10, 29);
    return _between(random, 30, 99);
  }

  final counts = [
    for (var place = 0; place < 4; place++)
      place <= highest && random.nextDouble() < _placePresence[place]
          ? drawCount(place)
          : 0
  ];

  if (counts.where((count) => count > 0).length < 2) return null;

  final value = counts[0] + 10 * counts[1] + 100 * counts[2] + 1000 * counts[3];
  if (value > biggest) return null;

  return Task(
    a: counts[0],
    b: counts[1],
    // Hundreds and thousands share the third field; see `Task.places`.
    c: 100 * counts[3] + counts[2],
    op: Operation.add,
    form: TaskForm.placeValue,
  );
}

Task _sampleClock(LessonSpec lesson, Random random) {
  final steps = 60 ~/ lesson.minuteStep;
  return Task(
    a: lesson.clock24 ? _between(random, 6, 23) : _between(random, 1, 12),
    b: random.nextInt(steps) * lesson.minuteStep,
    op: Operation.add,
    form: TaskForm.clock,
  );
}

/// An amount to lay out. Built by drawing a handful of coins and adding them
/// up, so it can always be laid with few pieces - a random amount would too
/// often need a fistful of ten-cent coins.
Task _sampleComposeAmount(Random random, Currency currency) {
  // Small pieces first: without the cap almost every draw would be euros,
  // and the cent coins would never come up.
  final pieces = _between(random, 2, 4);
  var total = 0;
  for (var i = 0; i < pieces; i++) {
    final values = currency.padPieces;
    total += values[random.nextInt(values.length - 2)];
  }
  return Task(
    a: total,
    b: 0,
    op: Operation.add,
    form: TaskForm.moneyCompose,
  );
}

/// A price and a round amount handed over. `a` is what is given and `b` the
/// price, so `a - b` is the change the child has to work out.
Task? _sampleChange(Random random, Currency currency) {
  final given = currency.handedAmounts;
  final handed = given[random.nextInt(given.length)];
  final price = _between(random, 1, handed ~/ 5 - 1) * 5;
  // Paying with a note that barely covers the price is not what anybody
  // does, and the change would be a single coin.
  if (handed - price < 10) return null;
  return Task(a: handed, b: price, op: Operation.sub, form: TaskForm.change);
}

/// A pile to count, drawn piece by piece and remembered by its seed.
Task? _sampleCount(CountKind kind, Random random, Currency currency) {
  final values = kind.denominations(currency);
  final count = _between(random, kind.minPieces, kind.maxPieces);
  final List<int> pieces;
  if (kind == CountKind.mixed) {
    // At least one coin and one whole piece by construction.
    final coins = [for (final v in values) if (v < 100) v];
    final wholes = [for (final v in values) if (v >= 100) v];
    final small = _between(random, 1, count - 1);
    pieces = [
      for (var i = 0; i < count; i++)
        i < small
            ? coins[random.nextInt(coins.length)]
            : wholes[random.nextInt(wholes.length)],
    ];
  } else {
    pieces = [
      for (var i = 0; i < count; i++) values[random.nextInt(values.length)],
    ];
  }
  final total = pieces.fold<int>(0, (sum, p) => sum + p);
  if (!kind.accepts(pieces, total)) return null;
  return Task(
    a: total,
    b: pileSeed(kind, currency, pieces),
    c: kind.code,
    op: Operation.add,
    form: TaskForm.moneyCount,
  );
}

/// Plus and minus with whole euros, results from 5 to 100. Round tens are
/// let through only now and then, or half the lesson would be tens.
Task? _sampleWholeMoney(Operation op, Random random) {
  final int a;
  final int b;
  if (op == Operation.add) {
    a = _between(random, 2, 98);
    b = _between(random, 1, 100 - a);
    if (a + b < 5) return null;
  } else {
    a = _between(random, 10, 100);
    b = _between(random, 2, a - 5);
  }
  if ((a % 10 == 0 || b % 10 == 0) && random.nextInt(5) != 0) return null;
  return Task(a: a * 100, b: b * 100, op: op, form: TaskForm.moneyWhole);
}

/// Share of the amounts to convert that have a zero in the middle: 3,05.
const double _zeroCentShare = 0.4;

/// An amount from 1,05 to 19,95 to write the other way round.
Task _sampleMoneyConversion(Operation op, Random random) {
  final cents = random.nextDouble() < _zeroCentShare
      ? 5
      : 5 * _between(random, 2, 19);
  return Task(
    a: 100 * _between(random, 1, 19) + cents,
    b: 0,
    op: op,
    form: TaskForm.moneyConvert,
  );
}

/// What is missing up to a round amount. Never from a whole euro: that would
/// be a subtraction of small numbers.
Task? _sampleFill(Random random) {
  const targets = [100, 200, 500, 1000, 2000, 5000];
  final target = targets[random.nextInt(targets.length)];
  final given = 5 * _between(random, 1, target ~/ 5 - 1);
  if (given % 100 == 0) return null;
  return Task(a: given, b: target, op: Operation.add, form: TaskForm.moneyFill);
}

/// An amount from 0,55 to 50 to round to whole units, never one already.
/// The border cases lie around the half: 45, 50 and 55 cents.
int _amountToRound(Random random) {
  bool isBorder(int cents) => cents >= 45 && cents <= 55;
  final border = random.nextDouble() < _borderShare;
  while (true) {
    final cents = 5 * _between(random, 1, 19);
    if (isBorder(cents) != border) continue;
    final amount = 100 * _between(random, 0, 49) + cents;
    if (amount >= 55) return amount;
  }
}

/// Two amounts to round and then add or take away.
Task? _sampleMoneyEstimate(Operation op, Random random) {
  final task = Task(
    a: _amountToRound(random),
    b: _amountToRound(random),
    op: op,
    form: TaskForm.moneyEstimate,
  );
  if (op == Operation.sub && task.a <= task.b) return null;
  final result = task.moneyAnswer;
  return result < 100 || result > 10000 ? null : task;
}

/// Two different things, one to three of each.
Task? _sampleShopping(TaskForm form, Random random) {
  final first = shopItems[random.nextInt(shopItems.length)];
  final second = shopItems[random.nextInt(shopItems.length)];
  if (first == second) return null;
  final lines = [
    Purchase(first, _between(random, 1, 3)),
    Purchase(second, _between(random, 1, 3)),
  ];
  final task = Task(
    a: lines[0].stored,
    b: lines[1].stored,
    op: Operation.add,
    form: form,
  );
  final limit = form == TaskForm.shopping ? 6000 : 3000;
  return task.shoppingTotal > limit ? null : task;
}

/// Two amounts of money, held in cents. Both land on five cents, the way
/// prices and pocket money do.
Task? _sampleMoney(LessonSpec lesson, Operation op, Random random) {
  int amount(int maxCents) => _between(random, 1, maxCents ~/ 5) * 5;

  if (op == Operation.add) {
    final a = amount(1500);
    final b = amount(2000 - a);
    if (b < 5) return null;
    return Task(a: a, b: b, op: op, form: TaskForm.money);
  }

  final a = _between(random, 4, 400) * 5;
  final b = amount(a - 5);
  if (b < 5) return null;
  return Task(a: a, b: b, op: op, form: TaskForm.money);
}

/// A product from the small times table. When the lesson drills one row, that
/// factor is fixed and the other runs 1..10; both orders come up equally
/// often, because `3 · 7` and `7 · 3` are both worth recognising.
Task _sampleProduct(LessonSpec lesson, Random random) {
  final table = lesson.timesTable;
  final int a;
  final int b;

  if (table != null) {
    final other = _between(random, 1, 10);
    (a, b) = random.nextBool() ? (table, other) : (other, table);
  } else {
    final (big, small) = switch (lesson.scale) {
      FactorScale.table => (_between(random, 1, 10), _between(random, 1, 10)),
      // A whole ten: the same table fact with a zero appended.
      FactorScale.tens => (_between(random, 2, 9) * 10, _between(random, 2, 9)),
      FactorScale.twoDigit => (
          _between(random, 11, 25),
          _between(random, 2, 9)
        ),
    };
    (a, b) = random.nextBool() ? (big, small) : (small, big);
  }
  return Task(a: a, b: b, op: Operation.mul, form: lesson.form);
}

/// A division built backwards from its answer, so it always stays inside the
/// small times table. Lessons in [TaskForm.remainder] always leave something
/// over - that is what they are called after.
Task? _sampleQuotient(LessonSpec lesson, Random random) {
  // A reverse-table lesson divides by its own row and nothing else; the rest
  // draw a divisor freely.
  final divisor = lesson.timesTable ?? _between(random, 2, 10);
  final quotient = switch (lesson.scale) {
    FactorScale.table => _between(random, 1, 10),
    FactorScale.tens => _between(random, 2, 9) * 10,
    FactorScale.twoDigit => _between(random, 11, 25),
  };
  final remainder = lesson.form == TaskForm.remainder
      ? _between(random, 1, divisor - 1)
      : 0;

  final dividend = divisor * quotient + remainder;
  final limit = lesson.scale == FactorScale.table ? 100 : 999;
  if (dividend > limit) return null;
  return Task(a: dividend, b: divisor, op: Operation.div, form: lesson.form);
}

/// Punkt vor Strich: a point term (`·` or `:`, whichever [point] is) plus a
/// stroke term (`+` or `−`), with the point one always worked out first - on
/// either side of the stroke, both orders are drilled equally.
///
/// The point term is drawn first, in the small times table and never by 1:
/// no rule about ordering two calculations is worth teaching through `· 1`.
/// The stroke term's range then depends on the point term's value, so it is
/// built backwards from it exactly like [_sampleQuotient] builds a division
/// backwards from its answer - only here what stays inside 1..100 is the
/// whole term, not just the point half of it.
Task? _sampleChain(Operation point, Random random) {
  final int p1;
  final int p2;
  final int value;

  if (point == Operation.mul) {
    final f1 = _between(random, 2, 10);
    final f2 = _between(random, 2, 10);
    value = f1 * f2;
    // Capped well under 100, or the stroke term has no room left to add or
    // subtract a second number and stay in range.
    if (value > 90) return null;
    (p1, p2) = (f1, f2);
  } else {
    final divisor = _between(random, 2, 10);
    final quotient = _between(random, 2, 10);
    final dividend = divisor * quotient;
    if (dividend > 90) return null;
    value = quotient;
    (p1, p2) = (dividend, divisor);
  }

  final plus = random.nextBool();
  final pointFirst = random.nextBool();

  final int c;
  if (plus) {
    // Both orders read the same here: `a·b + c` and `c + a·b` need the same
    // room for c, whichever side the point term is on.
    if (value > 98) return null;
    c = _between(random, 2, 100 - value);
  } else if (pointFirst) {
    // `a·b − c` must not go below 1.
    if (value < 3) return null;
    c = _between(random, 2, value - 1);
  } else {
    // `c − a·b` must not go below 1 either, and starting two above the
    // point term keeps the answer off 1: `52 − 51` reads as a trick rather
    // than as practice.
    if (value > 98) return null;
    c = _between(random, value + 2, 100);
  }

  final stroke = plus ? Operation.add : Operation.sub;
  return pointFirst
      ? Task(a: p1, b: p2, op: point, c: c, op2: stroke, form: TaskForm.chain)
      : Task(
          a: c, b: p1, op: stroke, c: p2, op2: point, form: TaskForm.chain);
}

/// Draws a sum or difference and returns it only if it satisfies the lesson's
/// carry rule.
Task? _sampleSum(LessonSpec lesson, Operation op, Random random) {
  final int a;
  final int b;

  // Operands of 1 are allowed: "+1" and "-1" are real facts about neighbouring
  // numbers. How often they show up is capped by the easy-operand budget in
  // generateTasks, not by a rule against them here.
  //
  // Subtractions keep a minimum difference, because near-identical operands
  // like 74 - 73 read as a trick rather than as practice. Up to 20 that margin
  // stays small: 12 - 9 is a textbook Zehnerübergang. Equal operands are the
  // deliberate exception - "8 - 8 = 0" is a fact worth knowing, so it is drawn
  // now and then instead of being designed away.
  final zeroResult = op == Operation.sub && random.nextInt(12) == 0;

  switch ((lesson.group, op)) {
    case (LessonGroup.firstSteps, Operation.add):
      // Never past six, and never a task that is only about zero.
      a = _between(random, 1, 5);
      b = _between(random, 1, 6 - a);
    case (LessonGroup.firstSteps, Operation.sub):
      a = _between(random, 2, 6);
      b = _between(random, 1, a - 1);
    case (LessonGroup.upTo10, Operation.add):
      a = _between(random, 1, 9);
      final maxB = 10 - a;
      b = _between(random, 1, maxB);
    case (LessonGroup.upTo10, Operation.sub):
      a = _between(random, 3, 10);
      b = zeroResult ? a : _between(random, 1, a - 1);
    case (LessonGroup.upTo20, Operation.add):
      a = _between(random, 2, 18);
      final maxB = 20 - a;
      if (maxB < 1) return null;
      b = _between(random, 1, maxB);
      if (a + b < 5) return null;
    case (LessonGroup.upTo20, Operation.sub):
      a = _between(random, 6, 20);
      final maxB = a - 2;
      if (maxB < 1) return null;
      b = zeroResult ? a : _between(random, 1, maxB);
    case (LessonGroup.upTo100, Operation.add):
      a = _between(random, 10, 89);
      final maxB = 100 - a;
      if (maxB < 1) return null;
      b = _between(random, 1, maxB);
    case (LessonGroup.upTo100, Operation.sub):
      a = _between(random, 21, 100);
      final maxB = a - 5;
      if (maxB < 1) return null;
      b = zeroResult ? a : _between(random, 1, maxB);
    case (LessonGroup.upTo1000, Operation.add):
      a = _between(random, 100, 979);
      final maxB = 999 - a;
      if (maxB < 1) return null;
      b = _between(random, 1, maxB);
    case (LessonGroup.upTo1000, Operation.sub):
      a = _between(random, 110, 999);
      final maxB = a - 10;
      if (maxB < 1) return null;
      b = zeroResult ? a : _between(random, 1, maxB);
    // Whole thousands and whole hundreds: draw the multiples themselves, so
    // the numbers are round by construction rather than by rejection.
    case (LessonGroup.withThousands, Operation.add) when lesson.roundTo > 0:
      final step = lesson.roundTo;
      a = step * _between(random, 1, 9999 ~/ step - 1);
      final maxB = (9999 - a) ~/ step;
      if (maxB < 1) return null;
      b = step * _between(random, 1, maxB);
    case (LessonGroup.withThousands, Operation.sub) when lesson.roundTo > 0:
      final step = lesson.roundTo;
      a = step * _between(random, 2, 9999 ~/ step);
      final maxB = a ~/ step - 1;
      if (maxB < 1) return null;
      b = zeroResult ? a : step * _between(random, 1, maxB);
    // Four-digit numbers for real. The second operand starts at 100 so the
    // task is not a four-digit number with a crumb added to it.
    case (LessonGroup.withThousands, Operation.add):
      a = _between(random, 1000, 8999);
      final maxB = 9999 - a;
      if (maxB < 100) return null;
      b = _between(random, 100, maxB);
    case (LessonGroup.withThousands, Operation.sub):
      a = _between(random, 1100, 9999);
      final maxB = a - 100;
      if (maxB < 100) return null;
      b = zeroResult ? a : _between(random, 100, maxB);
    case (LessonGroup.timesTables, _):
    case (LessonGroup.reverseTimesTables, _):
    case (LessonGroup.timesAndDivision, _):
    case (LessonGroup.everyday, _):
    case (LessonGroup.money, _):
    case (LessonGroup.rounding, _):
    case (LessonGroup.written, _):
    case (LessonGroup.writtenMulDiv, _):
    case (LessonGroup.measures, _):
      // Unreachable: those groups only ever ask for products and quotients,
      // and _sample dispatches those elsewhere.
      return null;
    case (_, Operation.mul):
    case (_, Operation.div):
      return null;
  }

  // Places that count as a "Übergang": only the ones digit up to 100, ones and
  // tens up to 1000. A carry out of the tens digit up to 100 would mean
  // crossing 100, which the ranges above already exclude. Up to 10 nothing can
  // cross at all, which is why those lessons all use CarryMode.any.
  final places = switch (lesson.group) {
    LessonGroup.upTo1000 => 2,
    // Ones, tens and hundreds can all carry below ten thousand.
    LessonGroup.withThousands => 3,
    _ => 1,
  };
  final crosses = op == Operation.add
      ? _hasCarry(a, b, places)
      : _hasBorrow(a, b, places);

  switch (lesson.carry) {
    case CarryMode.none:
      if (crosses) return null;
    case CarryMode.required:
      if (!crosses) return null;
    case CarryMode.any:
      break;
  }

  // Column arithmetic up to 10000 keeps the four-digit number in front.
  if (lesson.group == LessonGroup.withThousands &&
      lesson.carry == CarryMode.required &&
      b < 1000) {
    return Task(a: a, b: b, op: op, form: lesson.form);
  }

  // The ranges above draw the first operand from the wide end and the second
  // from what is left, so without this every single addition would read
  // "68 + 13" and never "13 + 68". Both orders belong in practice.
  if (op == Operation.add && random.nextBool()) {
    return Task(a: b, b: a, op: op, form: lesson.form);
  }
  return Task(a: a, b: b, op: op, form: lesson.form);
}

/// True if adding [a] and [b] carries out of any of the lowest [places] digits.
bool _hasCarry(int a, int b, int places) {
  var divisor = 1;
  for (var i = 0; i < places; i++) {
    if ((a ~/ divisor) % 10 + (b ~/ divisor) % 10 >= 10) return true;
    divisor *= 10;
  }
  return false;
}

/// True if subtracting [b] from [a] needs to borrow at any of the lowest
/// [places] digits.
bool _hasBorrow(int a, int b, int places) {
  var divisor = 1;
  for (var i = 0; i < places; i++) {
    if ((a ~/ divisor) % 10 < (b ~/ divisor) % 10) return true;
    divisor *= 10;
  }
  return false;
}

int _between(Random random, int min, int max) =>
    min + random.nextInt(max - min + 1);
