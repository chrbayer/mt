import 'package:flutter/foundation.dart';

import '../../domain/clock_speech.dart';
import '../../domain/lesson.dart';
import '../../domain/money.dart';
import '../../domain/task.dart';

/// Visual state of the answer box after a submission.
enum AnswerFeedback { none, correct, wrong }

/// Which box the keypad writes into. Only a division with remainder has two.
enum AnswerField { primary, second }

/// How much help the current task offers. Help costs nothing extra: the
/// wrong attempts that led to it have already counted.
enum HelpLevel { none, tip, solution }

/// Wrong attempts at the same task after which a tip appears ...
const int tipAfterWrongAttempts = 2;

/// ... and after which the solution does.
const int solutionAfterWrongAttempts = 3;

/// Drives one practice run: current task, typed digits, timing and results.
///
/// Deliberately free of any widget code so the rules - especially "the clock
/// keeps running through wrong answers" - can be tested directly.
class PracticeController extends ChangeNotifier {
  final LessonSpec lesson;
  final List<Task> tasks;
  final Stopwatch _stopwatch;

  /// How the language of the app tells the time. It decides which hour a
  /// spoken time names (the second answer of a [TaskForm.clockPhrase] task)
  /// and in which order the two boxes are filled. The screen takes it from
  /// the active locale; German is the default.
  final ClockSpeech speech;

  /// The money of the app's language. In dollars the amount is written
  /// `$3.05`, so the cents box holds two digits and keeps a leading zero.
  final Currency currency;

  int _index = 0;
  String _input = '';
  String _secondInput = '';
  late AnswerField _field = _firstField;

  /// Set by tapping a box that already holds something: the next digit starts
  /// it over instead of being appended to a number that was wrong.
  bool _replaceOnType = false;

  /// The coins and notes tapped so far, newest last. Only a
  /// [TaskForm.moneyCompose] task collects any.
  final List<int> _pieces = [];

  /// The small carry numbers of a written calculation, by column. Notes for
  /// the child only: never checked, never stored.
  final Map<int, int> _notes = {};

  /// The note box of a written multiplication or division that the next
  /// digit goes into, null while the digits go into the answer.
  int? _selectedNote;

  int _wrongForCurrentTask = 0;
  AnswerFeedback _feedback = AnswerFeedback.none;
  bool _paused = false;
  bool _finished = false;
  final List<TaskResult> _results = [];

  PracticeController({
    required this.lesson,
    required this.tasks,
    Stopwatch? stopwatch,
    this.speech = ClockSpeech.de,
    this.currency = Currency.euro,
  })  : assert(tasks.isNotEmpty, 'a run needs at least one task'),
        _stopwatch = stopwatch ?? Stopwatch() {
    _stopwatch.start();
  }

  Task get currentTask => tasks[_index];

  /// The box a task starts in. Always the primary one - except for a spoken
  /// time in a language that says the hour first ([ClockSpeech.hourFirst],
  /// French "3 heures et quart"): there the hour is entered first and the
  /// word second. The stored answers do not move; only the order of entry.
  AnswerField get _firstField =>
      currentTask.form == TaskForm.clockPhrase && speech.hourFirst
          ? AnswerField.second
          : AnswerField.primary;

  /// The box that comes after [_firstField].
  AnswerField get _lastField => _firstField == AnswerField.primary
      ? AnswerField.second
      : AnswerField.primary;

  int? get _expectedSecond => currentTask.expectedSecondIn(speech);

  /// Whether the active box holds the cents behind a decimal point.
  bool get _inCentsBox =>
      currency == Currency.usDollar &&
      _field == AnswerField.second &&
      currentTask.asksUnitsAndCents;
  int get index => _index;
  int get taskCount => tasks.length;
  String get input => _input;

  /// Content of the second box - the remainder, the cents, the minutes.
  String get secondInput => _secondInput;

  /// Which box the keypad currently fills.
  AnswerField get activeField => _field;

  /// Whether the boxes can be tapped to choose which one to fill. Only for
  /// the time: hour and minute are two separate readings of one clock face,
  /// and a child may well see the minutes first. The end of a time span is
  /// entered like a clock.
  bool get canSelectField =>
      currentTask.form == TaskForm.clock ||
      currentTask.form == TaskForm.clockPhrase ||
      currentTask.form == TaskForm.spanEnd;

  /// The coins and notes laid out so far, in the order they were tapped.
  List<int> get pieces => List.unmodifiable(_pieces);

  /// What is noted above the line of a written addition or subtraction, per
  /// column, ones first (where there is no slot). Empty for every other task.
  List<int> get notes => [
        if (currentTask.form == TaskForm.column)
          for (var i = 0; i < currentTask.columns; i++) _notes[i] ?? 0,
      ];

  /// The note boxes of a written multiplication (by column, ones first) or
  /// division (by digit of the dividend, from the left); null where nothing
  /// is noted. Empty for every other task. See [Task.noteSlots].
  List<int?> get slotNotes => [
        if (currentTask.form == TaskForm.writtenMulDiv)
          for (var i = 0; i <= currentTask.columns; i++) _notes[i],
      ];

  /// The note box waiting for a digit, if one is.
  int? get selectedNote => _selectedNote;

  /// Whether this task asks for two numbers.
  bool get hasSecondField => _expectedSecond != null;

  AnswerFeedback get feedback => _feedback;

  /// Wrong attempts at the task on screen.
  int get wrongAttemptsOnTask => _wrongForCurrentTask;

  /// Grows with the wrong attempts, stays while typing and starts over with
  /// the next task.
  HelpLevel get helpLevel => _wrongForCurrentTask >= solutionAfterWrongAttempts
      ? HelpLevel.solution
      : _wrongForCurrentTask >= tipAfterWrongAttempts
          ? HelpLevel.tip
          : HelpLevel.none;
  bool get isPaused => _paused;
  bool get isFinished => _finished;
  List<TaskResult> get results => List.unmodifiable(_results);

  /// Wrong attempts across the whole run, including the current task.
  int get wrongAttempts =>
      _results.fold<int>(0, (sum, r) => sum + r.wrongAttempts) +
      _wrongForCurrentTask;

  /// Summed time of finished tasks plus the one currently on screen.
  ///
  /// As soon as an answer is correct its time is already in [_results], so the
  /// still-running stopwatch must not be counted a second time.
  int get elapsedMs {
    final done = _results.fold<int>(0, (sum, r) => sum + r.elapsedMs);
    final currentTaskRecorded =
        _finished || _feedback == AnswerFeedback.correct;
    return done + (currentTaskRecorded ? 0 : _stopwatch.elapsedMilliseconds);
  }

  /// While [AnswerFeedback.correct] is shown the box is locked so a fast
  /// tapper cannot type into the next task before it appears.
  bool get _acceptsInput =>
      !_finished && !_paused && _feedback != AnswerFeedback.correct;

  String get _active =>
      _field == AnswerField.primary ? _input : _secondInput;

  void _setActive(String value) {
    if (_field == AnswerField.primary) {
      _input = value;
    } else {
      _secondInput = value;
    }
  }

  /// All the key methods return whether the press **changed anything**. A
  /// tenth digit, a backspace on an empty box, a tap while the green flash is
  /// still up: those are pressed keys that did nothing, and the screen owes
  /// them no click. Only the controller can tell the difference.
  bool pressDigit(int digit) {
    if (!_acceptsInput) return false;
    // Typing right after a mistake is allowed and clears the red state - the
    // child should not have to wait out an animation.
    if (_feedback == AnswerFeedback.wrong) _feedback = AnswerFeedback.none;
    // A selected note box takes this one digit; the answer is next again.
    if (_selectedNote != null) {
      _notes[_selectedNote!] = digit;
      _selectedNote = null;
      notifyListeners();
      return true;
    }
    // Written down column by column: the next digit goes to the left of the
    // ones already there, and a 0 is a digit like any other.
    if (currentTask.entersFromRight) {
      if (_input.length >= currentTask.maxAnswerDigits) return false;
      _input = '$digit$_input';
      notifyListeners();
      return true;
    }
    if (_replaceOnType) {
      _replaceOnType = false;
      _setActive('');
    }
    // A bare 0 is a legitimate answer - "8 - 8", "17 : 4 Rest 1" - so it can
    // be typed. A following digit replaces it instead of producing "07" -
    // except on the clock, where "00" and "05" are how the minutes look.
    if (_active == '0' && !currentTask.keepsLeadingZero && !_inCentsBox) {
      _setActive('$digit');
    } else {
      final limit = _inCentsBox ? 2 : currentTask.maxAnswerDigits;
      if (_active.length >= limit) return false;
      _setActive('$_active$digit');
    }
    notifyListeners();
    return true;
  }

  /// Taps a note box ([Task.noteSlots]). Above a written addition or
  /// subtraction it steps through empty, 1, and with three summands 2. In a
  /// multiplication or division any digit can be noted, so a tap selects the
  /// box for the next digit typed, and a second tap lets go again.
  bool tapNote(int slot) {
    if (!_acceptsInput || !currentTask.noteSlots.contains(slot)) return false;
    if (_feedback == AnswerFeedback.wrong) _feedback = AnswerFeedback.none;
    if (currentTask.form == TaskForm.column) {
      // Never more than one less than there are numbers.
      _notes[slot] = ((_notes[slot] ?? 0) + 1) % currentTask.summands.length;
    } else {
      _selectedNote = _selectedNote == slot ? null : slot;
    }
    notifyListeners();
    return true;
  }

  /// Taps one of the boxes to fill it next, where [canSelectField] allows it.
  bool selectField(AnswerField field) {
    if (!_acceptsInput || !canSelectField || field == _field) return false;
    if (_feedback == AnswerFeedback.wrong) _feedback = AnswerFeedback.none;
    _field = field;
    _replaceOnType = _active.isNotEmpty;
    notifyListeners();
    return true;
  }

  /// Taps one of the spoken forms. It replaces whatever was chosen before -
  /// there is nothing to append to, so there is nothing to delete either.
  bool pressPhrase(int index) {
    if (!_acceptsInput) return false;
    if (_feedback == AnswerFeedback.wrong) _feedback = AnswerFeedback.none;
    // Choosing a word is the primary answer whichever box was active.
    _field = AnswerField.primary;
    _replaceOnType = false;
    _input = '$index';
    notifyListeners();
    return true;
  }

  /// Lays down one coin or note. The answer to such a task is not a typed
  /// number but the pile itself, so the box shows the running total.
  bool pressPiece(int cents) {
    if (!_acceptsInput) return false;
    if (_feedback == AnswerFeedback.wrong) _feedback = AnswerFeedback.none;
    _pieces.add(cents);
    _input = '${_pieces.fold<int>(0, (sum, c) => sum + c)}';
    notifyListeners();
    return true;
  }

  /// Sweeps the whole pile away at once.
  ///
  /// Taking six coins off one at a time to start over is six taps of the same
  /// key, and a child who has lost count wants to start over, not to undo.
  bool clearPieces() {
    if (!_acceptsInput || _pieces.isEmpty) return false;
    if (_feedback == AnswerFeedback.wrong) _feedback = AnswerFeedback.none;
    _pieces.clear();
    _input = '';
    notifyListeners();
    return true;
  }

  bool backspace() {
    if (!_acceptsInput) return false;
    _replaceOnType = false;
    final wasRed = _feedback == AnswerFeedback.wrong;
    if (wasRed) _feedback = AnswerFeedback.none;
    // With a note box selected the key empties that one and lets go of it.
    if (_selectedNote != null) {
      _notes.remove(_selectedNote);
      _selectedNote = null;
      notifyListeners();
      return true;
    }
    // A pile is taken apart piece by piece, not digit by digit: deleting a
    // digit off the total would leave an amount nobody laid down.
    if (_pieces.isNotEmpty) {
      _pieces.removeLast();
      _input = _pieces.isEmpty
          ? ''
          : '${_pieces.fold<int>(0, (sum, c) => sum + c)}';
      notifyListeners();
      return true;
    }
    var changed = wasRed;
    if (_active.isEmpty) {
      // Backing out of the empty second box returns to the first, so a
      // mistyped first number can still be corrected. Not where the box can
      // simply be tapped: there the key stays in the box it is clearing.
      if (_field == _lastField && !canSelectField) {
        _field = _firstField;
        changed = true;
      }
    } else {
      // The digit typed last: at the left end where the entry runs leftwards.
      _setActive(currentTask.entersFromRight
          ? _active.substring(1)
          : _active.substring(0, _active.length - 1));
      changed = true;
    }
    notifyListeners();
    return changed;
  }

  /// Checks the typed number. Returns the resulting feedback so the screen can
  /// trigger the matching sound/haptic and schedule the next task.
  AnswerFeedback submit() {
    if (!_acceptsInput) return AnswerFeedback.none;
    // The green key is about the answer: a note box still waiting is let go.
    if (_selectedNote != null) {
      _selectedNote = null;
      notifyListeners();
    }
    if (_active.isEmpty) return AnswerFeedback.none;

    _replaceOnType = false;

    // One of two boxes still empty: move there rather than judge. The answer
    // is only half given, and saying now which half is wrong would hand over
    // the other. Usually that is the second box - but a tap may have filled
    // that one first.
    if (hasSecondField && (_input.isEmpty || _secondInput.isEmpty)) {
      _field = _input.isEmpty ? AnswerField.primary : AnswerField.second;
      notifyListeners();
      return AnswerFeedback.none;
    }

    final answer = int.parse(_input);
    // Behind a decimal point "5" reads as fifty cents.
    final second = currency == Currency.usDollar &&
            currentTask.asksUnitsAndCents &&
            _secondInput.length == 1
        ? '${_secondInput}0'
        : _secondInput;
    final secondMatches =
        !hasSecondField || int.parse(second) == _expectedSecond;
    if (answer == currentTask.expected && secondMatches) {
      _results.add(
        TaskResult(
          task: currentTask,
          elapsedMs: _stopwatch.elapsedMilliseconds,
          wrongAttempts: _wrongForCurrentTask,
        ),
      );
      _feedback = AnswerFeedback.correct;
    } else {
      // The stopwatch is not touched: the measured time is the time until the
      // correct answer, retries included.
      _wrongForCurrentTask++;
      _input = '';
      _secondInput = '';
      _pieces.clear();
      _field = _firstField;
      _feedback = AnswerFeedback.wrong;
    }
    notifyListeners();
    return _feedback;
  }

  /// Moves on after a correct answer; called by the screen once the green
  /// flash has been shown.
  void advance() {
    if (_feedback != AnswerFeedback.correct) return;
    _feedback = AnswerFeedback.none;
    _input = '';
    _secondInput = '';
    _pieces.clear();
    _notes.clear();
    _selectedNote = null;
    _wrongForCurrentTask = 0;

    if (_index + 1 >= tasks.length) {
      _finished = true;
      _stopwatch.stop();
    } else {
      _index++;
      _stopwatch
        ..reset()
        ..start();
      _field = _firstField;
    }
    notifyListeners();
  }

  /// Called when the app goes to the background. Without this a run left open
  /// over lunch would look like a catastrophic time.
  void pause() {
    if (_paused || _finished) return;
    _paused = true;
    _stopwatch.stop();
    notifyListeners();
  }

  void resume() {
    if (!_paused || _finished) return;
    _paused = false;
    _stopwatch.start();
    notifyListeners();
  }

  /// Results of an aborted run, so the session can still be stored (marked
  /// incomplete and excluded from statistics).
  List<TaskResult> get partialResults => results;
}
