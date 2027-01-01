import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/api/errors/api_error_code.dart';
import 'package:meowlog/api/errors/api_exception.dart';

import 'package:meowlog/api/util/guard.dart';

// 送出一個值之後拋出 error，用來確認錯誤之前送出的值也會原樣送出
Stream<int> _emitThenThrow(Object error) async* {
  yield 1;
  throw error;
}

void main() {
  group('api/util/guard', () {
    testGuardApiCall();
    testGuardApiStream();
  });
}

void testGuardApiCall() {
  group('guardApiCall', () {
    test('正常回傳', () async {
      expect(await guardApiCall(() async => 1), 1);
    });

    test('ApiException 原樣拋出', () async {
      const ApiException error = ApiException(CommonErrorCode.noFieldToUpdate, detail: 'test');

      await expectLater(
        () => guardApiCall<int>(() async => throw error),
        throwsA(same(error))
      );
    });

    test('其他例外轉成 internal', () async {
      await expectLater(
        () => guardApiCall<int>(() async => throw Exception('test')),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.internal))
      );
    });
  });
}

void testGuardApiStream() {
  group('guardApiStream', () {
    test('正常送出', () async {
      expect(await guardApiStream(() => Stream.fromIterable([1, 2])).toList(), [1, 2]);
    });

    test('ApiException 原樣送出', () async {
      const ApiException error = ApiException(CommonErrorCode.noFieldToUpdate, detail: 'test');

      await expectLater(
        guardApiStream(() => _emitThenThrow(error)),
        emitsInOrder([1, emitsError(same(error))])
      );
    });

    test('其他例外轉成 internal', () async {
      await expectLater(
        guardApiStream(() => _emitThenThrow(Exception('test'))),
        emitsInOrder([1, emitsError(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.internal))])
      );
    });
  });
}