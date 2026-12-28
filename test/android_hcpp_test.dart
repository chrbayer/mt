import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Without the entry the Flutter tool decides by its channel: off on stable,
/// on where it finds none - which is how F-Droid checks it out. The two APKs
/// then differ in the manifest and F-Droid cannot take over our signature.
void main() {
  test('the manifest fixes EnableHcpp instead of leaving it to Flutter', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(
      manifest,
      matches(RegExp(
        r'<meta-data\s+'
        r'android:name="io\.flutter\.embedding\.android\.EnableHcpp"\s+'
        r'android:value="false"\s*/>',
      )),
    );
  });
}
