import 'dart:async';

import 'package:meowlog/api/feed_acceptance_api.dart';
import 'package:meowlog/models/feed_acceptance.dart';

// 畫面測試用的假 FeedAcceptanceApi（畫面實作規範第 5 段）
class FakeFeedAcceptanceApi implements FeedAcceptanceApi {
  // watchList：每次呼叫都建立新的 StreamController（重試時會重新訂閱）；
  // 記錄參數 feedID，測試以 listControllers.last 送出資料或錯誤
  final List<int?> watchListCalls = [];
  final List<StreamController<List<FeedAcceptance>>> listControllers = [];

  // setAcceptance：記錄參數；setAcceptanceGate 不是 null 時，等它完成才回應（測試儲存完成前的狀態）；
  // setAcceptanceError 不是 null 時拋出
  final List<({int feedID, int catID, String acceptanceOptText})> setAcceptanceCalls = [];
  ApiException? setAcceptanceError;
  Completer<void>? setAcceptanceGate;

  // clearAcceptance：記錄參數；clearAcceptanceGate、clearAcceptanceError 同 setAcceptance
  final List<({int feedID, int catID})> clearAcceptanceCalls = [];
  ApiException? clearAcceptanceError;
  Completer<void>? clearAcceptanceGate;

  // setNote：記錄參數；setNoteGate、setNoteError 同 setAcceptance
  final List<({int feedID, int catID, String note})> setNoteCalls = [];
  ApiException? setNoteError;
  Completer<void>? setNoteGate;

  @override
  Stream<List<FeedAcceptance>> watchList({int? feedID}) {
    watchListCalls.add(feedID);

    final StreamController<List<FeedAcceptance>> controller = StreamController<List<FeedAcceptance>>();
    listControllers.add(controller);
    return controller.stream;
  }

  @override
  Future<void> setAcceptance({required int feedID, required int catID, required String acceptanceOptText}) async {
    setAcceptanceCalls.add((feedID: feedID, catID: catID, acceptanceOptText: acceptanceOptText));

    final Completer<void>? gate = setAcceptanceGate;
    if (gate != null) await gate.future;

    final ApiException? error = setAcceptanceError;
    if (error != null) throw error;
  }

  @override
  Future<void> clearAcceptance({required int feedID, required int catID}) async {
    clearAcceptanceCalls.add((feedID: feedID, catID: catID));

    final Completer<void>? gate = clearAcceptanceGate;
    if (gate != null) await gate.future;

    final ApiException? error = clearAcceptanceError;
    if (error != null) throw error;
  }

  @override
  Future<void> setNote({required int feedID, required int catID, required String note}) async {
    setNoteCalls.add((feedID: feedID, catID: catID, note: note));

    final Completer<void>? gate = setNoteGate;
    if (gate != null) await gate.future;

    final ApiException? error = setNoteError;
    if (error != null) throw error;
  }
}
