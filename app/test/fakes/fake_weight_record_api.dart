import 'dart:async';

import 'package:meowlog/api/weight_record_api.dart';

// 畫面測試用的假 WeightRecordApi（畫面實作規範第 5 段）
class FakeWeightRecordApi implements WeightRecordApi {
  // create：記錄參數；createGate 不是 null 時，等它完成才回應（測試儲存中的狀態）；
  // createError 不是 null 時拋出，否則回傳 createResult
  final List<({int catID, DateTime eventDate, int weightInGrams})> createCalls = [];
  int createResult = 1;
  ApiException? createError;
  Completer<void>? createGate;

  @override
  Future<int> create({required int catID, required DateTime eventDate, required int weightInGrams}) async {
    createCalls.add((catID: catID, eventDate: eventDate, weightInGrams: weightInGrams));

    final Completer<void>? gate = createGate;
    if (gate != null) await gate.future;

    final ApiException? error = createError;
    if (error != null) throw error;

    return createResult;
  }
}
