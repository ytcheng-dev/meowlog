import 'package:flutter/foundation.dart'; 

import '../errors/api_exception.dart';
import '../errors/api_error_code.dart';

Future<T> guardApiCall<T>(Future<T> Function() apiCall) async {
  try{
    return await apiCall();
  }
  on ApiException {
    rethrow;
  }
  catch(e, stack) {
    if (kDebugMode) {
      debugPrint('$e\n$stack');
    }

    throw const ApiException(CommonErrorCode.internal);
  }
}

// 用 await for 而不是 yield*：yield* 會把內層 Stream 的錯誤直接轉送出去，try／catch 接不到
Stream<T> guardApiStream<T>(Stream<T> Function() apiStream) async* {
  try {
    await for (final T value in apiStream()) {
      yield value;
    }
  }
  on ApiException {
    rethrow;
  }
  catch(e, stack) {
    if (kDebugMode) {
      debugPrint('$e\n$stack');
    }

    throw const ApiException(CommonErrorCode.internal);
  }
}