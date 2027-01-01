import 'dart:async';

import 'package:meowlog/api/feed_api.dart';
import 'package:meowlog/constants/feed_status.dart';
import 'package:meowlog/models/feed.dart';

// 畫面測試用的假 FeedApi（畫面實作規範第 5 段）
class FakeFeedApi implements FeedApi {
  // watchList：每次呼叫都建立新的 StreamController（重試時會重新訂閱）；
  // 首頁同時監看三種分類，所以依 status 分開保存，測試以 listControllers[status]!.last 送出資料或錯誤
  final List<FeedStatus> watchListCalls = [];
  final Map<FeedStatus, List<StreamController<List<Feed>>>> listControllers = {};

  // watchView：每次呼叫都建立新的 StreamController（重試時會重新訂閱）；
  // 測試以 viewControllers.last 送出資料或錯誤
  final List<int> watchViewCalls = [];
  final List<StreamController<Feed>> viewControllers = [];

  // list：記錄參數；listGate 不是 null 時，等它完成才回應（測試讀取中的狀態）；
  // listError 不是 null 時拋出，否則回傳 listResult
  final List<FeedStatus> listCalls = [];
  List<Feed> listResult = [];
  ApiException? listError;
  Completer<void>? listGate;

  // endCurrentFeeds：記錄參數；endCurrentFeedsGate、endCurrentFeedsError 同 list
  final List<DateTime> endCurrentFeedsCalls = [];
  ApiException? endCurrentFeedsError;
  Completer<void>? endCurrentFeedsGate;

  // create：記錄參數；createGate、createError 同 list，沒有錯誤時回傳 createResult
  final List<({String foodName, DateTime? startDate, DateTime? endDate, String? feedGranuleOptText, String? note})> createCalls = [];
  int createResult = 2;
  ApiException? createError;
  Completer<void>? createGate;

  // update：記錄參數；updateGate、updateError 同 list
  final List<({
    int feedID,
    String? foodName,
    DateTime? startDate, bool clearStartDate,
    DateTime? endDate, bool clearEndDate,
    String? feedGranuleOptText, bool clearFeedGranuleOptText,
    String? note, bool clearNote
  })> updateCalls = [];
  ApiException? updateError;
  Completer<void>? updateGate;

  // delete：記錄參數；deleteError 不是 null 時拋出
  final List<int> deleteCalls = [];
  ApiException? deleteError;

  @override
  Stream<List<Feed>> watchList({required FeedStatus status}) {
    watchListCalls.add(status);

    final StreamController<List<Feed>> controller = StreamController<List<Feed>>();
    listControllers.putIfAbsent(status, () => []).add(controller);
    return controller.stream;
  }

  @override
  Stream<Feed> watchView(int feedID) {
    watchViewCalls.add(feedID);

    final StreamController<Feed> controller = StreamController<Feed>();
    viewControllers.add(controller);
    return controller.stream;
  }

  @override
  Future<List<Feed>> list({required FeedStatus status, int? pageNo, int? pageSize}) async {
    listCalls.add(status);

    final Completer<void>? gate = listGate;
    if (gate != null) await gate.future;

    final ApiException? error = listError;
    if (error != null) throw error;

    return listResult;
  }

  @override
  Future<void> endCurrentFeeds({required DateTime endDate}) async {
    endCurrentFeedsCalls.add(endDate);

    final Completer<void>? gate = endCurrentFeedsGate;
    if (gate != null) await gate.future;

    final ApiException? error = endCurrentFeedsError;
    if (error != null) throw error;
  }

  @override
  Future<int> create({required String foodName, DateTime? startDate, DateTime? endDate, String? feedGranuleOptText, String? note}) async {
    createCalls.add((foodName: foodName, startDate: startDate, endDate: endDate, feedGranuleOptText: feedGranuleOptText, note: note));

    final Completer<void>? gate = createGate;
    if (gate != null) await gate.future;

    final ApiException? error = createError;
    if (error != null) throw error;

    return createResult;
  }

  @override
  Future<void> update(int feedID, {
    String? foodName,
    DateTime? startDate, bool clearStartDate = false,
    DateTime? endDate, bool clearEndDate = false,
    String? feedGranuleOptText, bool clearFeedGranuleOptText = false,
    String? note, bool clearNote = false,
  }) async {
    updateCalls.add((
      feedID: feedID,
      foodName: foodName,
      startDate: startDate, clearStartDate: clearStartDate,
      endDate: endDate, clearEndDate: clearEndDate,
      feedGranuleOptText: feedGranuleOptText, clearFeedGranuleOptText: clearFeedGranuleOptText,
      note: note, clearNote: clearNote
    ));

    final Completer<void>? gate = updateGate;
    if (gate != null) await gate.future;

    final ApiException? error = updateError;
    if (error != null) throw error;
  }

  @override
  Future<void> delete(int feedID) async {
    deleteCalls.add(feedID);

    final ApiException? error = deleteError;
    if (error != null) throw error;
  }
}
