import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/shared/format_util.dart';

void main() {
  group('shared/format_util', () {
    testFormatDate();
    testFormatDateTime();
  });
}

void testFormatDate() {
  group('formatDate', () {
    test('以 yyyy/MM/dd 顯示，月和日補零', () {
      expect(formatDate(DateTime(2021, 5, 3)), equals('2021/05/03'));
    });

    test('不顯示時間', () {
      expect(formatDate(DateTime(2026, 10, 12, 23, 59)), equals('2026/10/12'));
    });
  });
}

void testFormatDateTime() {
  group('formatDateTime', () {
    // 用本機時間轉成 UTC 當輸入，不受執行測試的時區影響；少了 toLocal() 時，在 UTC 以外的時區會變紅
    test('轉成手機的時區，以 yyyy/MM/dd HH:mm 顯示', () {
      expect(formatDateTime(DateTime(2026, 10, 12, 21, 5).toUtc()), equals('2026/10/12 21:05'));
    });

    test('月、日、時、分補零', () {
      expect(formatDateTime(DateTime(2026, 1, 2, 3, 4).toUtc()), equals('2026/01/02 03:04'));
    });
  });
}
