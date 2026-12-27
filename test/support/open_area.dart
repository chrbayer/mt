import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mathe_trainer/domain/lesson.dart';

/// The card of the area a group is shown in. The two times table groups
/// share one, named after the forward one.
Finder areaCard(LessonGroup group) => find.byKey(Key('area-${group.name}'));

/// Scrolls until [finder] is built and on screen, inside the scroll view with
/// [scrollKey] - the start screen ('catalogue') or an area screen ('area').
Future<void> scrollTo(
  WidgetTester tester,
  Finder finder, {
  String scrollKey = 'catalogue',
}) async {
  for (var i = 0; i < 20 && finder.evaluate().isEmpty; i++) {
    await tester.drag(find.byKey(Key(scrollKey)), const Offset(0, -400));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
}

/// From the start screen into one area.
Future<void> openArea(WidgetTester tester, LessonGroup group) async {
  await scrollTo(tester, areaCard(group));
  await tester.tap(areaCard(group));
  await tester.pumpAndSettle();
}
