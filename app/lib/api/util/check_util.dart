import 'package:clock/clock.dart';

import '../errors/api_exception.dart';
import '../errors/api_error_code.dart';

// 使用：checkID(catID, CatErrorCode.invalidID);
void checkID(int id, ApiErrorCode code) {
  if (id < 1) throw ApiException(code);
}

// 使用：final trimmedName = trimNotEmpty(name, CatErrorCode.invalidName);
String trimNotEmpty(String value, ApiErrorCode code) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) throw ApiException(code);
  return trimmed;
}

// 使用：checkPagination(pageNo, pageSize);
void checkPagination(int? pageNo, int? pageSize) {
  if (pageSize != null && pageSize < 1) throw const ApiException(CommonErrorCode.invalidPagination);
  if (pageNo != null && pageNo < 1) throw const ApiException(CommonErrorCode.invalidPagination);
  if (pageNo != null && pageSize == null) throw const ApiException(CommonErrorCode.invalidPagination);
}

// 使用：checkDateNotFuture(endDate, FeedErrorCode.invalidEndDate, detail: 'endDate 不可是未來的日期');
// 「今天」用 clock.now() 的本地日期；只比較年月日，例如今天晚上 11 點不算未來的日期
void checkDateNotFuture(DateTime date, ApiErrorCode code, {String? detail}) {
  if (_dateOnly(date).isAfter(_dateOnly(clock.now()))) throw ApiException(code, detail: detail);
}

DateTime _dateOnly(DateTime date) {
  return DateTime(date.year, date.month, date.day);
}
