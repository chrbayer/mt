import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/lesson.dart';

void main() {
  // Bolts are worked out from the stored times every time they are shown, so
  // a target must never go down: children would lose bolts they have.
  test('the bolt targets of the harder lessons', () {
    int target(String id) => lessonById(id).targetMsPerTask;

    expect(target('mul_two_digit'), 10500);
    expect(target('div_two_digit'), 10500);
    expect(target('clock_24'), 10000);
    expect(target('mul_tens'), 7000);
    expect(target('clock_half'), 8000);
  });
}
