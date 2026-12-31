import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the Arabic has no fatha, shadda, tanwin or other small marks', () {
    final marks = RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670]');
    for (final path in [
      'lib/l10n/app_ar.arb',
      'android/app/src/main/res/values-ar/strings.xml',
    ]) {
      expect(
        File(path).readAsLinesSync().where(marks.hasMatch),
        isEmpty,
        reason: path,
      );
    }
  });
}
