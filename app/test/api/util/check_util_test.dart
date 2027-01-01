import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/api/errors/api_error_code.dart';
import 'package:meowlog/api/errors/api_exception.dart';

import 'package:meowlog/api/util/check_util.dart';

void main() {
  group('api/util/check_util', () {
    testCheckDateNotFuture();
  });
}

void testCheckDateNotFuture() {
  group('checkDateNotFuture', () {
    // 固定的「今天」：不放在午夜
    final DateTime fixedNow = DateTime(2026, 8, 15, 15, 30);

    test('昨天', () {
      withClock(Clock.fixed(fixedNow), () => checkDateNotFuture(DateTime(2026, 8, 14, 23, 59), FeedErrorCode.invalidEndDate));
    });

    test('今天（時間較晚）', () {
      withClock(Clock.fixed(fixedNow), () => checkDateNotFuture(DateTime(2026, 8, 15, 23, 59), FeedErrorCode.invalidEndDate));
    });

    test('明天（時間較早）', () {
      expect(
        () => withClock(Clock.fixed(fixedNow), () => checkDateNotFuture(DateTime(2026, 8, 16), FeedErrorCode.invalidEndDate)),
        throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', FeedErrorCode.invalidEndDate)
          .having((e) => e.detail, 'detail', isNull))
      );
    });

    test('有給 detail', () {
      expect(
        () => withClock(Clock.fixed(fixedNow), () => checkDateNotFuture(DateTime(2026, 8, 16), FeedErrorCode.invalidEndDate, detail: 'test')),
        throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', FeedErrorCode.invalidEndDate)
          .having((e) => e.detail, 'detail', 'test'))
      );
    });
  });
}
