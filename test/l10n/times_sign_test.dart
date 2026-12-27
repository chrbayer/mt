import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/lesson.dart';
import 'package:mathe_trainer/domain/task.dart';
import 'package:mathe_trainer/l10n/l10n.dart';
import 'package:mathe_trainer/l10n/lesson_texts.dart';
import 'package:mathe_trainer/l10n/task_texts.dart';

import '../support/l10n.dart';

/// French, English and Italian schools write 3 × 4, German ones 3 · 4. A
/// native reader pointed it out (GitHub #2).
void main() {
  const product = Task(a: 3, b: 4, op: Operation.mul, form: TaskForm.result);
  const gap = Task(a: 3, b: 4, op: Operation.mul, form: TaskForm.gap);
  const chain = Task(
    a: 40,
    b: 3,
    c: 6,
    op: Operation.sub,
    op2: Operation.mul,
    form: TaskForm.chain,
  );

  test('German keeps the dot', () {
    expect(taskPrefix(deL10n, product), '3 · 4 =');
    expect(taskPrefix(deL10n, chain), '40 − 3 · 6 =');
  });

  test('French and English write a cross, on screen and on the tile', () {
    for (final l10n in [frL10n, enL10n]) {
      expect(taskPrefix(l10n, product), '3 × 4 =');
      expect(taskPrefix(l10n, gap), '3 ×');
      expect(renderTask(l10n, chain, '22'), '40 − 3 × 6 = 22');
    }
  });

  test('no lesson description uses another sign than its problems', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      final other = l10n.taskTimesSign == '×' ? '·' : '×';
      for (final lesson in lessonCatalog) {
        expect(lessonDescription(l10n, lesson), isNot(contains(other)),
            reason: '${locale.languageCode} ${lesson.id}');
      }
    }
  });
}
