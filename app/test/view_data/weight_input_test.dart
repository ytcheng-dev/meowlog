import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/view_data/weight_input.dart';

void main() {
  group('view_data/weight_input', () {
    testValid();
    testRounding();
    testInvalid();
  });
}

void testValid() {
  for (final (String text, int weightInGrams) in [
    ('4.25', 4250),
    ('12', 12000),
    ('.5', 500),
    ('5.', 5000),
    ('05', 5000),
    ('0.01', 10),
    ('30', 30000)
  ]) {
    test('「$text」換算成 $weightInGrams 公克', () {
      expect(weightInGramsFromInput(text), equals(weightInGrams));
    });
  }
}

void testRounding() {
  test('0.01～30.00 公斤每 0.01 都換算正確（四捨五入，不直接捨去小數）', () {
    // 直接捨去小數會算錯的值，例如 2.01 * 1000 在浮點數是 2009.9999999999998
    final List<String> truncationErrors = [];

    for (int cents = 1; cents <= 3000; cents++) {
      final String text = (cents / 100).toStringAsFixed(2);
      expect(weightInGramsFromInput(text), equals(cents * 10), reason: text);

      if ((double.parse(text) * 1000).truncate() != cents * 10) truncationErrors.add(text);
    }

    // 至少有一個值直接捨去小數會算錯，這個測試才驗證得到四捨五入
    expect(truncationErrors, isNotEmpty);
  });
}

void testInvalid() {
  for (final (String text, String reason) in [
    ('', '沒填'),
    ('.', '不是數字'),
    ('0', '不大於 0'),
    ('0.00', '不大於 0'),
    ('30.01', '超過 30 公斤'),
    ('123', '超過 30 公斤，例如漏打小數點')
  ]) {
    test('「$text」（$reason）回傳 null', () {
      expect(weightInGramsFromInput(text), isNull);
    });
  }

  test('很長的數字（400 個 9，換成 double 是 Infinity）回傳 null，不拋出例外', () {
    expect(weightInGramsFromInput('9' * 400), isNull);
  });
}
