import './errors/api_error_code.dart';
import './errors/api_exception.dart';
import './util/guard.dart';
import './util/check_util.dart';

import '../constants/feed_status.dart';
import '../entity/feed_entity.dart';
import '../entity/trans/feed_trans.dart';
import '../models/feed.dart';

export './errors/api_exception.dart' show ApiException;
export './errors/api_error_code.dart' show ApiErrorCode, CommonErrorCode, FeedErrorCode;

class FeedApi {
  FeedApi(this._feedEntity, this._feedTrans);

  final FeedEntity _feedEntity;
  final FeedTrans _feedTrans;

  Stream<Feed> watchView(int feedID) {
    return guardApiStream(() => _watchView(feedID));
  }

  Stream<List<Feed>> watchList({required FeedStatus status}) {
    return guardApiStream(() => _watchList(status: status));
  }

  Future<List<Feed>> list({required FeedStatus status, int? pageNo, int? pageSize}) {
    return guardApiCall(() => _list(status: status, pageNo: pageNo, pageSize: pageSize));
  }

  Future<int> create({required String foodName, DateTime? startDate, DateTime? endDate, String? feedGranuleOptText, String? note}) {
    return guardApiCall(() => _create(foodName: foodName, startDate: startDate, endDate: endDate, feedGranuleOptText: feedGranuleOptText, note: note));
  }

  Future<void> update(int feedID, {
    String? foodName,
    DateTime? startDate, bool clearStartDate = false,
    DateTime? endDate, bool clearEndDate = false,
    String? feedGranuleOptText, bool clearFeedGranuleOptText = false,
    String? note, bool clearNote = false,
  }) {
    return guardApiCall(() => _update(feedID,
      foodName: foodName,
      startDate: startDate, clearStartDate: clearStartDate,
      endDate: endDate, clearEndDate: clearEndDate,
      feedGranuleOptText: feedGranuleOptText, clearFeedGranuleOptText: clearFeedGranuleOptText,
      note: note, clearNote: clearNote
    ));
  }

  Future<void> delete(int feedID) {
    return guardApiCall(() => _delete(feedID));
  }

  Future<void> endCurrentFeeds({required DateTime endDate}) {
    return guardApiCall(() => _endCurrentFeeds(endDate: endDate));
  }

  Stream<Feed> _watchView(int feedID) async* {
    // checkIn
    checkID(feedID, FeedErrorCode.invalidID);

    // checkArguments

    await for (final Feed? feed in _feedEntity.watchQuery(feedID)) {
      // checkPermission
      if (feed == null) {
        throw const ApiException(FeedErrorCode.invalidID);
      }

      // run
      yield feed;
    }
  }

  Stream<List<Feed>> _watchList({required FeedStatus status}) async* {
    // checkIn
    // checkArguments
    // checkPermission

    // run
    final condition = _toCondition(status);
    yield* _feedEntity.watchList(hasStartDate: condition.hasStartDate, hasEndDate: condition.hasEndDate);
  }

  Future<List<Feed>> _list({required FeedStatus status, int? pageNo, int? pageSize}) async {
    // checkIn

    // checkArguments
    checkPagination(pageNo, pageSize);

    // checkPermission

    // run
    final condition = _toCondition(status);
    return await _feedEntity.list(hasStartDate: condition.hasStartDate, hasEndDate: condition.hasEndDate, pageNo: pageNo, pageSize: pageSize);
  }

  Future<int> _create({required String foodName, DateTime? startDate, DateTime? endDate, String? feedGranuleOptText, String? note}) async {
    // checkIn
    final String trimmedFoodName = trimNotEmpty(foodName, FeedErrorCode.invalidFoodName);

    if (startDate != null) checkDateNotFuture(startDate, FeedErrorCode.invalidStartDate);
    if (endDate != null) checkDateNotFuture(endDate, FeedErrorCode.invalidEndDate, detail: 'endDate 不可是未來的日期');

    // checkArguments
    _checkDateOrder(startDate, endDate);

    // checkPermission

    // run
    return await _feedEntity.create(
      foodName: trimmedFoodName,
      startDate: startDate,
      endDate: endDate,
      feedGranuleOptText: _trimOrNull(feedGranuleOptText),
      note: _trimOrNull(note)
    );
  }

  Future<void> _update(int feedID, {
    String? foodName,
    DateTime? startDate, bool clearStartDate = false,
    DateTime? endDate, bool clearEndDate = false,
    String? feedGranuleOptText, bool clearFeedGranuleOptText = false,
    String? note, bool clearNote = false,
  }) async {
    // checkIn
    checkID(feedID, FeedErrorCode.invalidID);

    final String? trimmedFoodName = foodName == null ? null : trimNotEmpty(foodName, FeedErrorCode.invalidFoodName);

    if (startDate != null) checkDateNotFuture(startDate, FeedErrorCode.invalidStartDate);
    if (endDate != null) checkDateNotFuture(endDate, FeedErrorCode.invalidEndDate, detail: 'endDate 不可是未來的日期');

    // checkArguments
    if (startDate != null && clearStartDate) {
      throw const ApiException(FeedErrorCode.startDateConflict);
    }
    if (endDate != null && clearEndDate) {
      throw const ApiException(FeedErrorCode.endDateConflict);
    }
    if (feedGranuleOptText != null && clearFeedGranuleOptText) {
      throw const ApiException(FeedErrorCode.feedGranuleOptTextConflict);
    }
    if (note != null && clearNote) {
      throw const ApiException(FeedErrorCode.noteConflict);
    }
    if (foodName == null &&
        startDate == null && !clearStartDate &&
        endDate == null && !clearEndDate &&
        feedGranuleOptText == null && !clearFeedGranuleOptText &&
        note == null && !clearNote) {
      throw const ApiException(CommonErrorCode.noFieldToUpdate);
    }

    // checkPermission
    final Feed feed = await _requireFeed(feedID);

    // 以修改後的值檢查日期之間的規則
    final DateTime? newStartDate = clearStartDate ? null : (startDate ?? feed.startDate);
    final DateTime? newEndDate = clearEndDate ? null : (endDate ?? feed.endDate);
    _checkDateOrder(newStartDate, newEndDate);

    // run
    // 選填的文字去掉空白後是空字串時，轉成 clearXxx: true
    final String? trimmedFeedGranuleOptText = _trimOrNull(feedGranuleOptText);
    final String? trimmedNote = _trimOrNull(note);

    await _feedEntity.update(feedID,
      foodName: trimmedFoodName,
      startDate: startDate, clearStartDate: clearStartDate,
      endDate: endDate, clearEndDate: clearEndDate,
      feedGranuleOptText: trimmedFeedGranuleOptText,
      clearFeedGranuleOptText: clearFeedGranuleOptText || (feedGranuleOptText != null && trimmedFeedGranuleOptText == null),
      note: trimmedNote,
      clearNote: clearNote || (note != null && trimmedNote == null)
    );
  }

  Future<void> _delete(int feedID) async {
    // checkIn
    checkID(feedID, FeedErrorCode.invalidID);

    // checkArguments

    // checkPermission
    await _requireFeed(feedID);

    // run
    // 接受度由外鍵的 ON DELETE CASCADE 一併刪除
    await _feedEntity.delete(feedID);
  }

  Future<void> _endCurrentFeeds({required DateTime endDate}) async {
    // checkIn
    checkDateNotFuture(endDate, FeedErrorCode.invalidEndDate, detail: 'endDate 不可是未來的日期');

    // checkArguments

    // checkPermission
    // 找出要結束的飼料：正在食用，而且開始日不晚於 endDate
    final condition = _toCondition(FeedStatus.current);
    final List<Feed> feeds = await _feedEntity.list(hasStartDate: condition.hasStartDate, hasEndDate: condition.hasEndDate, startDateTo: endDate);

    // run
    if (feeds.isEmpty) return;

    await _feedTrans.endFeeds(feeds.map((f) => f.feedID).toList(), endDate: endDate);
  }

  // 「分類的條件」：status 對應的 FeedEntity 條件
  ({bool hasStartDate, bool? hasEndDate}) _toCondition(FeedStatus status) {
    return switch (status) {
      FeedStatus.stock => (hasStartDate: false, hasEndDate: null),
      FeedStatus.current => (hasStartDate: true, hasEndDate: false),
      FeedStatus.history => (hasStartDate: true, hasEndDate: true),
    };
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  // 有 endDate 時必須有 startDate，而且 endDate 不早於 startDate。update 傳入修改後的值
  void _checkDateOrder(DateTime? startDate, DateTime? endDate) {
    if (endDate == null) return;

    if (startDate == null) {
      throw const ApiException(FeedErrorCode.invalidEndDate, detail: '有 endDate 時必須有 startDate');
    }
    if (_dateOnly(endDate).isBefore(_dateOnly(startDate))) {
      throw const ApiException(FeedErrorCode.invalidEndDate, detail: 'endDate 不可早於 startDate');
    }
  }

  // 選填的文字：去掉前後空白，空字串轉成 null
  String? _trimOrNull(String? value) {
    final String? trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  // 使用：final Feed feed = await _requireFeed(feedID);
  Future<Feed> _requireFeed(int feedID) async {
    final Feed? feed = await _feedEntity.query(feedID);
    if (feed == null) throw const ApiException(FeedErrorCode.invalidID);
    return feed;
  }
}
