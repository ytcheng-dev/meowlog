import './errors/api_error_code.dart';
import './errors/api_exception.dart';
import './util/guard.dart';
import './util/check_util.dart';

import '../entity/cat_entity.dart';
import '../entity/feed_entity.dart';
import '../entity/feed_acceptance_entity.dart';
import '../models/cat.dart';
import '../models/feed.dart';
import '../models/feed_acceptance.dart';

export './errors/api_exception.dart' show ApiException;
export './errors/api_error_code.dart' show ApiErrorCode, CommonErrorCode, FeedAcceptanceErrorCode;

class FeedAcceptanceApi {
  FeedAcceptanceApi(this._feedAcceptanceEntity, this._feedEntity, this._catEntity);

  final FeedAcceptanceEntity _feedAcceptanceEntity;
  final FeedEntity _feedEntity;
  final CatEntity _catEntity;

  Stream<List<FeedAcceptance>> watchList({int? feedID}) {
    return guardApiStream(() => _watchList(feedID: feedID));
  }

  Future<void> setAcceptance({required int feedID, required int catID, required String acceptanceOptText}) {
    return guardApiCall(() => _setAcceptance(feedID: feedID, catID: catID, acceptanceOptText: acceptanceOptText));
  }

  Future<void> clearAcceptance({required int feedID, required int catID}) {
    return guardApiCall(() => _clearAcceptance(feedID: feedID, catID: catID));
  }

  Future<void> setNote({required int feedID, required int catID, required String note}) {
    return guardApiCall(() => _setNote(feedID: feedID, catID: catID, note: note));
  }

  Stream<List<FeedAcceptance>> _watchList({int? feedID}) async* {
    // checkIn
    if (feedID != null) {
      checkID(feedID, FeedAcceptanceErrorCode.invalidFeedID);
    }

    // checkArguments

    if (feedID == null) {
      // checkPermission

      // run
      yield* _feedAcceptanceEntity.watchList();
      return;
    }

    // 監看途中刪除飼料時，drift 依外鍵的 ON DELETE CASCADE 通知這個監看，所以每次送出都確認飼料存在
    await for (final List<FeedAcceptance> acceptances in _feedAcceptanceEntity.watchList(feedID: feedID)) {
      // checkPermission
      await _requireFeed(feedID);

      // run
      yield acceptances;
    }
  }

  Future<void> _setAcceptance({required int feedID, required int catID, required String acceptanceOptText}) async {
    // checkIn
    checkID(feedID, FeedAcceptanceErrorCode.invalidFeedID);
    checkID(catID, FeedAcceptanceErrorCode.invalidCatID);

    final String trimmedAcceptanceOptText = trimNotEmpty(acceptanceOptText, FeedAcceptanceErrorCode.invalidAcceptanceOptText);

    // checkArguments

    // checkPermission
    await _requireFeed(feedID);
    await _requireCat(catID);

    final FeedAcceptance? acceptance = await _findAcceptance(feedID, catID);

    // run
    if (acceptance != null) {
      await _feedAcceptanceEntity.update(acceptance.feedAcptID, acceptanceOptText: trimmedAcceptanceOptText);
    }
    else {
      await _feedAcceptanceEntity.create(feedID: feedID, catID: catID, acceptanceOptText: trimmedAcceptanceOptText);
    }
  }

  Future<void> _clearAcceptance({required int feedID, required int catID}) async {
    // checkIn
    checkID(feedID, FeedAcceptanceErrorCode.invalidFeedID);
    checkID(catID, FeedAcceptanceErrorCode.invalidCatID);

    // checkArguments

    // checkPermission
    await _requireFeed(feedID);
    await _requireCat(catID);

    final FeedAcceptance? acceptance = await _findAcceptance(feedID, catID);
    if (acceptance == null || acceptance.acceptanceOptText == null) {
      throw const ApiException(FeedAcceptanceErrorCode.notRated);
    }

    // run
    // 備註不受影響。接受度與備註都清空時，資料保留不刪除
    await _feedAcceptanceEntity.update(acceptance.feedAcptID, clearAcceptanceOptText: true);
  }

  Future<void> _setNote({required int feedID, required int catID, required String note}) async {
    // checkIn
    checkID(feedID, FeedAcceptanceErrorCode.invalidFeedID);
    checkID(catID, FeedAcceptanceErrorCode.invalidCatID);

    // checkArguments

    // checkPermission
    await _requireFeed(feedID);
    await _requireCat(catID);

    final FeedAcceptance? acceptance = await _findAcceptance(feedID, catID);

    // run
    final String trimmedNote = note.trim();

    if (trimmedNote.isNotEmpty) {
      if (acceptance != null) {
        await _feedAcceptanceEntity.update(acceptance.feedAcptID, note: trimmedNote);
      }
      else {
        await _feedAcceptanceEntity.create(feedID: feedID, catID: catID, note: trimmedNote);
      }
    }
    // 去掉空白後是空字串時刪除備註。資料保留不刪除，本來就沒有資料時什麼都不做
    else if (acceptance != null) {
      await _feedAcceptanceEntity.update(acceptance.feedAcptID, clearNote: true);
    }
  }

  // 「這隻貓對這款飼料」的接受度。因為資料表的 unique 限制，list 的結果是 0 筆或 1 筆
  Future<FeedAcceptance?> _findAcceptance(int feedID, int catID) async {
    final List<FeedAcceptance> acceptances = await _feedAcceptanceEntity.list(feedID: feedID, catID: catID);
    return acceptances.isEmpty ? null : acceptances.first;
  }

  // 使用：await _requireFeed(feedID);
  Future<Feed> _requireFeed(int feedID) async {
    final Feed? feed = await _feedEntity.query(feedID);
    if (feed == null) throw const ApiException(FeedAcceptanceErrorCode.invalidFeedID);
    return feed;
  }

  // 使用：await _requireCat(catID);
  Future<Cat> _requireCat(int catID) async {
    final Cat? cat = await _catEntity.query(catID);
    if (cat == null) throw const ApiException(FeedAcceptanceErrorCode.invalidCatID);
    return cat;
  }
}
