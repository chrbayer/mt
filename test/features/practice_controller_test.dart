import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/features/practice/practice_controller.dart';

/// Stopwatch whose elapsed time is advanced by the test, not by the clock.
class FakeStopwatch implements Stopwatch {
  Duration _elapsed = Duration.zero;
  bool _running = false;

  void advance(Duration by) {
    if (_running) _elapsed += by;
  }

  @override
  void start() => _running = true;

  @override
  void stop() => _running = false;

  @override
  void reset() => _elapsed = Duration.zero;

  @override
  bool get isRunning => _running;

  @override
  Duration get elapsed => _elapsed;

  @override
  int get elapsedMilliseconds => _elapsed.inMilliseconds;

  @override
  int get elapsedMicroseconds => _elapsed.inMicroseconds;

  @override
  int get elapsedTicks => _elapsed.inMicroseconds;

  @override
  int get frequency => 1000000;
}

const tasks = [
  Task(a: 47, b: 38, op: Operation.add, form: TaskForm.result), // 85
  Task(a: 12, b: 13, op: Operation.add, form: TaskForm.result), // 25
];

void main() {
  late FakeStopwatch clock;
  late PracticeController controller;

  setUp(() {
    clock = FakeStopwatch();
    controller = PracticeController(
      lesson: lessonById('add_100_carry'),
      tasks: tasks,
      stopwatch: clock,
    );
  });

  void type(String digits) {
    for (final digit in digits.split('')) {
      controller.pressDigit(int.parse(digit));
    }
  }

  test('a correct answer stores the elapsed time and advances', () {
    clock.advance(const Duration(milliseconds: 4200));
    type('85');
    expect(controller.submit(), AnswerFeedback.correct);
    expect(controller.results.single.elapsedMs, 4200);
    expect(controller.results.single.wrongAttempts, 0);

    controller.advance();
    expect(controller.index, 1);
    expect(controller.input, isEmpty);
    expect(controller.isFinished, isFalse);
  });

  test('a wrong answer clears the box but not the clock', () {
    clock.advance(const Duration(milliseconds: 3000));
    type('84');
    expect(controller.submit(), AnswerFeedback.wrong);
    expect(controller.input, isEmpty);
    expect(controller.wrongAttempts, 1);

    clock.advance(const Duration(milliseconds: 2500));
    type('85');
    controller.submit();

    // 3000 ms before the mistake plus 2500 ms after it.
    expect(controller.results.single.elapsedMs, 5500);
    expect(controller.results.single.wrongAttempts, 1);
  });

  test('typing after a mistake clears the red state immediately', () {
    type('84');
    controller.submit();
    expect(controller.feedback, AnswerFeedback.wrong);

    controller.pressDigit(8);
    expect(controller.feedback, AnswerFeedback.none);
    expect(controller.input, '8');
  });

  test('input is locked while the green flash is shown', () {
    type('85');
    controller.submit();
    controller.pressDigit(1);
    controller.backspace();
    expect(controller.input, '85');
  });

  test('the box takes at most three digits', () {
    type('1234');
    expect(controller.input, '123');
  });

  test('zero can be answered, and does not become a leading zero', () {
    type('0');
    expect(controller.input, '0');
    // A following digit replaces the 0 instead of making it "07".
    type('7');
    expect(controller.input, '7');
    type('0');
    expect(controller.input, '70');
  });

  test('an empty submission is ignored', () {
    expect(controller.submit(), AnswerFeedback.none);
    expect(controller.wrongAttempts, 0);
  });

  test('backspace removes the last digit', () {
    type('85');
    controller.backspace();
    expect(controller.input, '8');
  });

  group('a key press says whether it changed anything', () {
    // The click under a key hangs off this. A key that did nothing must stay
    // silent, or it tells the child the tap arrived when it did not.
    test('a digit is taken, a fourth one is not', () {
      expect(controller.pressDigit(1), isTrue);
      expect(controller.pressDigit(2), isTrue);
      expect(controller.pressDigit(3), isTrue);
      expect(controller.pressDigit(4), isFalse);
      expect(controller.input, '123');
    });

    test('a digit over a bare zero replaces it and counts', () {
      controller.pressDigit(0);
      expect(controller.pressDigit(7), isTrue);
      expect(controller.input, '7');
    });

    test('backspace only counts while there is something to delete', () {
      expect(controller.backspace(), isFalse);
      controller.pressDigit(8);
      expect(controller.backspace(), isTrue);
      expect(controller.backspace(), isFalse);
    });

    test('backspace counts when it clears the red state', () {
      type('12');
      controller.submit();
      expect(controller.backspace(), isTrue,
          reason: 'the red box goes back to normal - that is a change');
    });

    test('nothing counts while the green flash is up', () {
      type('85');
      controller.submit();
      expect(controller.pressDigit(1), isFalse);
      expect(controller.backspace(), isFalse);
    });

    test('nothing counts while paused', () {
      controller.pause();
      expect(controller.pressDigit(1), isFalse);
      expect(controller.backspace(), isFalse);
    });

    test('backspace out of the remainder box counts once', () {
      final division = PracticeController(
        lesson: lessonById('div_remainder'),
        tasks: const [
          Task(a: 17, b: 4, op: Operation.div, form: TaskForm.remainder),
        ],
        stopwatch: FakeStopwatch(),
      );
      division.pressDigit(4);
      division.submit(); // moves to the remainder box
      expect(division.activeField, AnswerField.second);
      expect(division.backspace(), isTrue, reason: 'back to the quotient');
      expect(division.activeField, AnswerField.primary);
    });

    test('a coin counts, and sweeping an empty pile does not', () {
      final money = PracticeController(
        lesson: lessonById('money_compose'),
        tasks: const [
          Task(a: 250, b: 0, op: Operation.add, form: TaskForm.moneyCompose),
        ],
        stopwatch: FakeStopwatch(),
      );
      expect(money.clearPieces(), isFalse);
      expect(money.pressPiece(100), isTrue);
      expect(money.backspace(), isTrue);
      expect(money.clearPieces(), isFalse);
      expect(money.pressPiece(50), isTrue);
      expect(money.clearPieces(), isTrue);
    });

    test('picking a spoken form always counts, even the same one twice', () {
      final phrase = PracticeController(
        lesson: lessonById('clock_words'),
        tasks: const [
          Task(a: 9, b: 45, op: Operation.add, form: TaskForm.clockPhrase),
        ],
        stopwatch: FakeStopwatch(),
      );
      expect(phrase.pressPhrase(2), isTrue);
      expect(phrase.pressPhrase(2), isTrue,
          reason: 'a choice re-made is still a choice arriving');
    });
  });

  test('pausing stops the clock, resuming continues it', () {
    clock.advance(const Duration(seconds: 2));
    controller.pause();
    clock.advance(const Duration(minutes: 30));
    expect(controller.isPaused, isTrue);

    controller.resume();
    clock.advance(const Duration(seconds: 3));
    type('85');
    controller.submit();
    expect(controller.results.single.elapsedMs, 5000);
  });

  test('input is refused while paused', () {
    controller.pause();
    type('85');
    expect(controller.input, isEmpty);
  });

  test('the run finishes after the last task', () {
    clock.advance(const Duration(seconds: 4));
    type('85');
    controller.submit();
    controller.advance();

    clock.advance(const Duration(seconds: 6));
    type('25');
    controller.submit();
    controller.advance();

    expect(controller.isFinished, isTrue);
    expect(controller.results, hasLength(2));
    expect(controller.elapsedMs, 10000);
    expect(clock.isRunning, isFalse);
  });

  test('the live clock never counts a solved task twice', () {
    clock.advance(const Duration(seconds: 4));
    type('85');
    controller.submit();
    // Still in the green flash: the 4 s belong to the result, not on top.
    expect(controller.elapsedMs, 4000);
    controller.advance();
    expect(controller.elapsedMs, 4000);
  });

  test('the clock restarts per task', () {
    clock.advance(const Duration(seconds: 4));
    type('85');
    controller.submit();
    controller.advance();

    clock.advance(const Duration(seconds: 6));
    type('25');
    controller.submit();
    expect(controller.results.last.elapsedMs, 6000);
  });

  group('division with remainder', () {
    late FakeStopwatch clock;
    late PracticeController division;

    setUp(() {
      clock = FakeStopwatch();
      division = PracticeController(
        lesson: lessonById('div_remainder'),
        tasks: const [
          Task(a: 17, b: 5, op: Operation.div, form: TaskForm.remainder),
        ],
        stopwatch: clock,
      );
    });

    void type(String digits) {
      for (final digit in digits.split('')) {
        division.pressDigit(int.parse(digit));
      }
    }

    test('the quotient is entered first, then the remainder', () {
      expect(division.hasSecondField, isTrue);
      expect(division.activeField, AnswerField.primary);

      type('3');
      // Confirming the first box only moves on - judging it now would give
      // away half the answer.
      expect(division.submit(), AnswerFeedback.none);
      expect(division.activeField, AnswerField.second);
      expect(division.input, '3');

      type('2');
      expect(division.secondInput, '2');
      expect(division.submit(), AnswerFeedback.correct);
      expect(division.results.single.wrongAttempts, 0);
    });

    test('a wrong remainder fails the whole task and starts over', () {
      type('3');
      division.submit();
      type('1');
      expect(division.submit(), AnswerFeedback.wrong);

      expect(division.input, isEmpty);
      expect(division.secondInput, isEmpty);
      expect(division.activeField, AnswerField.primary);
      expect(division.wrongAttempts, 1);
    });

    test('a wrong quotient fails too, even with the right remainder', () {
      type('4');
      division.submit();
      type('2');
      expect(division.submit(), AnswerFeedback.wrong);
      expect(division.wrongAttempts, 1);
    });

    test('backspace out of the empty remainder returns to the quotient', () {
      type('3');
      division.submit();
      expect(division.activeField, AnswerField.second);

      division.backspace();
      expect(division.activeField, AnswerField.primary);
      expect(division.input, '3');

      division.backspace();
      expect(division.input, isEmpty);
    });

    test('digits go into whichever box is active', () {
      type('3');
      division.submit();
      type('2');
      expect(division.input, '3');
      expect(division.secondInput, '2');
    });

    test('a remainder of zero can be entered', () {
      final exact = PracticeController(
        lesson: lessonById('div_remainder'),
        tasks: const [
          Task(a: 20, b: 5, op: Operation.div, form: TaskForm.remainder),
        ],
        stopwatch: FakeStopwatch(),
      );
      exact.pressDigit(4);
      exact.submit();
      exact.pressDigit(0);
      expect(exact.secondInput, '0');
      expect(exact.submit(), AnswerFeedback.correct);
    });

    test('the clock runs across both entries and the retry', () {
      clock.advance(const Duration(seconds: 3));
      type('3');
      division.submit();
      clock.advance(const Duration(seconds: 2));
      type('1');
      division.submit(); // wrong

      clock.advance(const Duration(seconds: 4));
      type('3');
      division.submit();
      type('2');
      division.submit();

      expect(division.results.single.elapsedMs, 9000);
      expect(division.results.single.wrongAttempts, 1);
    });
  });

  test('gap tasks are checked against the missing operand', () {
    final gap = PracticeController(
      lesson: lessonById('add_100_gap'),
      tasks: const [Task(a: 34, b: 37, op: Operation.add, form: TaskForm.gap)],
      stopwatch: FakeStopwatch(),
    );
    gap.pressDigit(7);
    gap.pressDigit(1);
    expect(gap.submit(), AnswerFeedback.wrong); // 71 is the result, not the gap
    gap.pressDigit(3);
    gap.pressDigit(7);
    expect(gap.submit(), AnswerFeedback.correct);
  });

  group('typing a time', () {
    PracticeController at(int hour, int minute) => PracticeController(
          lesson: lessonCatalog.firstWhere((l) => l.form == TaskForm.clock),
          tasks: [
            Task(a: hour, b: minute, op: Operation.add, form: TaskForm.clock),
          ],
          stopwatch: FakeStopwatch(),
        );

    test('minutes may be typed the way a digital clock shows them', () {
      for (final (minute, digits) in [(0, [0, 0]), (0, [0]), (5, [0, 5])]) {
        final time = at(3, minute);
        time.pressDigit(3);
        time.submit();
        for (final digit in digits) {
          expect(time.pressDigit(digit), isTrue);
        }
        expect(time.secondInput, digits.join());
        expect(time.submit(), AnswerFeedback.correct);
      }
    });

    test('neither box takes a third digit', () {
      final time = at(12, 45);
      time.pressDigit(1);
      time.pressDigit(2);
      expect(time.pressDigit(3), isFalse);
      expect(time.input, '12');
      time.submit();
      time.pressDigit(4);
      time.pressDigit(5);
      expect(time.pressDigit(0), isFalse);
      expect(time.secondInput, '45');
    });

    test('a tapped box is filled next, and the first digit starts it over', () {
      final time = at(4, 45);
      time.pressDigit(3);
      time.submit();
      time.pressDigit(4);
      time.pressDigit(5);
      expect(time.selectField(AnswerField.second), isFalse);
      expect(time.selectField(AnswerField.primary), isTrue);
      expect(time.input, '3');
      time.pressDigit(4);
      expect(time.input, '4');
      expect(time.secondInput, '45');
      // Both boxes are full, so the green key judges from here.
      expect(time.submit(), AnswerFeedback.correct);
      expect(time.selectField(AnswerField.second), isFalse);
    });

    test('minutes first: the green key goes to the empty hour', () {
      final time = at(4, 45);
      expect(time.selectField(AnswerField.second), isTrue);
      time.pressDigit(4);
      time.pressDigit(5);
      expect(time.submit(), AnswerFeedback.none);
      expect(time.activeField, AnswerField.primary);
      expect(time.wrongAttempts, 0);
      time.pressDigit(4);
      expect(time.submit(), AnswerFeedback.correct);
    });

    test('backspace stays in the minutes', () {
      final time = at(4, 45);
      time.pressDigit(4);
      time.submit();
      time.pressDigit(1);
      expect(time.backspace(), isTrue);
      expect(time.backspace(), isFalse);
      expect(time.activeField, AnswerField.second);
      expect(time.input, '4');
    });

    test('a remainder still follows the green key and backspace', () {
      final division = PracticeController(
        lesson: lessonCatalog.firstWhere((l) => l.form == TaskForm.remainder),
        tasks: const [
          Task(a: 17, b: 5, op: Operation.div, form: TaskForm.remainder),
        ],
        stopwatch: FakeStopwatch(),
      );
      expect(division.selectField(AnswerField.second), isFalse);
      division.pressDigit(3);
      division.submit();
      expect(division.backspace(), isTrue);
      expect(division.activeField, AnswerField.primary);
    });
  });

  test('a tip after two misses, the solution after three, per task', () {
    void miss() {
      controller.pressDigit(1);
      expect(controller.submit(), AnswerFeedback.wrong);
    }

    expect(controller.helpLevel, HelpLevel.none);
    miss();
    expect(controller.helpLevel, HelpLevel.none);
    miss();
    expect(controller.helpLevel, HelpLevel.tip);
    // It stays while typing.
    controller.pressDigit(8);
    expect(controller.helpLevel, HelpLevel.tip);
    controller.backspace();
    miss();
    expect(controller.helpLevel, HelpLevel.solution);
    miss();
    expect(controller.helpLevel, HelpLevel.solution);
    expect(controller.wrongAttemptsOnTask, 4);

    controller.pressDigit(8);
    controller.pressDigit(5);
    expect(controller.submit(), AnswerFeedback.correct);
    controller.advance();
    expect(controller.helpLevel, HelpLevel.none);
    // Help costs nothing on top: the misses are counted as before.
    expect(controller.wrongAttempts, 4);
  });

  group('time spans and conversions', () {
    PracticeController run(String lesson, Task task) => PracticeController(
          lesson: lessonById(lesson),
          tasks: [task],
          stopwatch: FakeStopwatch(),
        );

    void type(PracticeController controller, String digits) {
      for (final digit in digits.split('')) {
        controller.pressDigit(int.parse(digit));
      }
    }

    test('an end time keeps its leading zero and takes two digits', () {
      // 06:00 and five minutes: 06:05.
      final controller = run(
        'span_end',
        const Task(a: 360, b: 5, op: Operation.add, form: TaskForm.spanEnd),
      );
      type(controller, '06');
      expect(controller.input, '06');
      expect(controller.pressDigit(1), isFalse);
      controller.submit();
      type(controller, '05');
      expect(controller.secondInput, '05');
      expect(controller.submit(), AnswerFeedback.correct);
    });

    test('the two boxes of an end time can be tapped', () {
      final controller = run(
        'span_end',
        const Task(a: 855, b: 100, op: Operation.add, form: TaskForm.spanEnd),
      );
      expect(controller.canSelectField, isTrue);
      controller.selectField(AnswerField.second);
      type(controller, '55');
      controller.submit();
      type(controller, '15');
      expect(controller.submit(), AnswerFeedback.correct);
    });

    test('no minutes left over is typed as 0', () {
      final controller = run(
        'span_hours',
        const Task(a: 600, b: 180, op: Operation.add, form: TaskForm.spanHours),
      );
      type(controller, '3');
      controller.submit();
      type(controller, '0');
      expect(controller.submit(), AnswerFeedback.correct);
    });

    test('a conversion into two units takes three digits behind', () {
      final controller = run(
        'length_km_m',
        const Task(
            a: 2, b: 350, c: 2, op: Operation.div, form: TaskForm.convert),
      );
      expect(controller.hasSecondField, isTrue);
      type(controller, '2');
      controller.submit();
      type(controller, '350');
      expect(controller.secondInput, '350');
      expect(controller.submit(), AnswerFeedback.correct);
    });

    test('a conversion into the small unit takes four digits', () {
      final controller = run(
        'length_km_m',
        const Task(
            a: 2, b: 50, c: 2, op: Operation.mul, form: TaskForm.convert),
      );
      expect(controller.hasSecondField, isFalse);
      type(controller, '2050');
      expect(controller.input, '2050');
      expect(controller.submit(), AnswerFeedback.correct);
    });
  });

  group('written multiplication and division', () {
    const times =
        Task(a: 213, b: 3, op: Operation.mul, form: TaskForm.writtenMulDiv);
    const divide =
        Task(a: 852, b: 3, op: Operation.div, form: TaskForm.writtenMulDiv);
    const rest =
        Task(a: 857, b: 3, op: Operation.div, form: TaskForm.writtenMulDiv);

    PracticeController run(Task task) => PracticeController(
          lesson: lessonById('written_mul_div_mixed'),
          tasks: [task, task],
          stopwatch: FakeStopwatch(),
        );

    void press(PracticeController c, String digits) {
      for (final digit in digits.split('')) {
        c.pressDigit(int.parse(digit));
      }
    }

    test('a product fills from the right, with or without the zero', () {
      for (final typed in ['936', '9360']) {
        final c = run(times);
        press(c, typed);
        expect(c.input, typed == '936' ? '639' : '0639');
        expect(c.submit(), AnswerFeedback.correct, reason: typed);
      }
      final full = run(times);
      press(full, '9360');
      // One box more than the number has digits, and no more.
      expect(full.pressDigit(1), isFalse);
    });

    test('a quotient is typed from the left', () {
      final c = run(divide);
      press(c, '284');
      expect(c.input, '284');
      expect(c.hasSecondField, isFalse);
      expect(c.pressDigit(1), isFalse);
      expect(c.submit(), AnswerFeedback.correct);
    });

    test('a selected note box takes one digit', () {
      final c = run(times);
      expect(c.slotNotes, [null, null, null, null]);
      expect(c.tapNote(0), isFalse);
      expect(c.tapNote(4), isFalse);
      expect(c.tapNote(2), isTrue);
      expect(c.selectedNote, 2);
      expect(c.pressDigit(7), isTrue);
      expect(c.selectedNote, isNull);
      expect(c.slotNotes[2], 7);
      expect(c.input, '');
      press(c, '9');
      expect(c.input, '9');
      // Replacing what is there, a zero included.
      c.tapNote(2);
      c.pressDigit(0);
      expect(c.slotNotes[2], 0);
    });

    test('a second tap lets go, backspace empties', () {
      final c = run(times);
      c.tapNote(1);
      expect(c.tapNote(1), isTrue);
      expect(c.selectedNote, isNull);
      press(c, '4');
      expect(c.input, '4');

      c.tapNote(1);
      c.pressDigit(5);
      c.tapNote(1);
      expect(c.backspace(), isTrue);
      expect(c.slotNotes[1], isNull);
      expect(c.selectedNote, isNull);
      expect(c.input, '4');
      // An empty box that was selected: letting go is still something seen.
      c.tapNote(3);
      expect(c.backspace(), isTrue);
      expect(c.input, '4');
      expect(c.backspace(), isTrue);
      expect(c.input, '');
      expect(c.backspace(), isFalse);
    });

    test('the green key judges the answer and lets go of the box', () {
      final c = run(times);
      c.tapNote(1);
      expect(c.submit(), AnswerFeedback.none);
      expect(c.selectedNote, isNull);
      press(c, '936');
      c.tapNote(1);
      expect(c.submit(), AnswerFeedback.correct);
      expect(c.selectedNote, isNull);
      expect(c.tapNote(1), isFalse);
    });

    test('notes survive a wrong answer and go with the task', () {
      final c = run(divide);
      expect(c.slotNotes.take(2), [null, null]);
      expect(c.tapNote(2), isFalse);
      c.tapNote(0);
      c.pressDigit(2);
      press(c, '111');
      expect(c.submit(), AnswerFeedback.wrong);
      expect(c.slotNotes[0], 2);
      expect(c.input, '');
      press(c, '284');
      expect(c.submit(), AnswerFeedback.correct);
      c.advance();
      expect(c.slotNotes[0], isNull);
    });

    test('a remainder goes into the second box', () {
      final c = run(rest);
      expect(c.hasSecondField, isTrue);
      press(c, '285');
      expect(c.submit(), AnswerFeedback.none);
      expect(c.activeField, AnswerField.second);
      c.tapNote(1);
      c.pressDigit(1);
      expect(c.secondInput, '');
      press(c, '2');
      expect(c.secondInput, '2');
      expect(c.submit(), AnswerFeedback.correct);
    });
  });

  group('written calculations', () {
    const sub = Task(a: 503, b: 498, op: Operation.sub, form: TaskForm.column);
    const add = Task(a: 345, b: 278, op: Operation.add, form: TaskForm.column);
    const three = Task(
        a: 345, b: 278, c: 199, op: Operation.add, form: TaskForm.column);

    PracticeController written(List<Task> tasks) => PracticeController(
          lesson: lessonById('written_add_one'),
          tasks: tasks,
          stopwatch: FakeStopwatch(),
        );

    void press(PracticeController c, String digits) {
      for (final digit in digits.split('')) {
        c.pressDigit(int.parse(digit));
      }
    }

    test('fill from the right, the ones first', () {
      final c = written([add]);
      press(c, '3');
      expect(c.input, '3');
      press(c, '2');
      expect(c.input, '23');
      press(c, '6');
      expect(c.input, '623');
      // As many boxes as columns.
      expect(c.pressDigit(1), isFalse);
      expect(c.submit(), AnswerFeedback.correct);
    });

    test('a zero is a digit like any other, leading ones included', () {
      final short = written([sub])..pressDigit(5);
      expect(short.submit(), AnswerFeedback.correct);

      final padded = written([sub]);
      press(padded, '500');
      expect(padded.input, '005');
      expect(padded.submit(), AnswerFeedback.correct);

      final zeroFirst = written([add]);
      press(zeroFirst, '01');
      expect(zeroFirst.input, '10');
    });

    test('backspace takes the digit typed last', () {
      final c = written([add]);
      press(c, '32');
      expect(c.backspace(), isTrue);
      expect(c.input, '3');
      expect(c.backspace(), isTrue);
      expect(c.backspace(), isFalse);
    });

    test('a wrong attempt clears the digits and keeps the notes', () {
      final c = written([add, add]);
      expect(c.tapNote(1), isTrue);
      press(c, '111');
      expect(c.submit(), AnswerFeedback.wrong);
      expect(c.input, isEmpty);
      expect(c.notes, [0, 1, 0]);
      press(c, '326');
      expect(c.submit(), AnswerFeedback.correct);
      // Locked during the green flash.
      expect(c.tapNote(1), isFalse);
      c.advance();
      expect(c.notes, [0, 0, 0]);
    });

    test('a note cycles up to one less than there are numbers', () {
      final two = written([add]);
      expect(two.tapNote(2), isTrue);
      expect(two.notes, [0, 0, 1]);
      two.tapNote(2);
      expect(two.notes, [0, 0, 0]);

      final c = written([three]);
      final seen = <int>[];
      for (var i = 0; i < 3; i++) {
        c.tapNote(1);
        seen.add(c.notes[1]);
      }
      expect(seen, [1, 2, 0]);
    });

    test('there is no slot above the ones or past the last column', () {
      final c = written([add]);
      expect(c.tapNote(0), isFalse);
      expect(c.tapNote(3), isFalse);
      c.pause();
      expect(c.tapNote(1), isFalse);
      expect(controller.tapNote(1), isFalse);
      expect(controller.notes, isEmpty);
    });

    test('a note is never judged', () {
      final c = written([add])..tapNote(2);
      press(c, '326');
      expect(c.submit(), AnswerFeedback.correct);
    });
  });
}
