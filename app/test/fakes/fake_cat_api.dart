import 'dart:async';

import 'package:meowlog/api/cat_api.dart';
import 'package:meowlog/models/cat.dart';

// 畫面測試用的假 CatApi（畫面實作規範第 5 段）
class FakeCatApi implements CatApi {
  // watchView：每次呼叫都建立新的 StreamController（重試時會重新訂閱）；
  // 測試以 viewControllers.last 送出資料或錯誤
  final List<int> watchViewCalls = [];
  final List<StreamController<Cat>> viewControllers = [];

  // watchList：每次呼叫都建立新的 StreamController（重試、進入已封存的貓都會重新訂閱）；
  // 測試以 listControllers.last 送出資料或錯誤
  final List<bool?> watchListCalls = [];
  final List<StreamController<List<Cat>>> listControllers = [];

  // setArchived：記錄參數；setArchivedError 不是 null 時拋出
  final List<({int catID, bool isArchived})> setArchivedCalls = [];
  ApiException? setArchivedError;

  // delete：記錄參數；deleteError 不是 null 時拋出
  final List<int> deleteCalls = [];
  ApiException? deleteError;

  // create：記錄參數；createGate 不是 null 時，等它完成才回應（測試儲存中的狀態）；
  // createError 不是 null 時拋出，否則回傳 createResult
  final List<({String name, DateTime? birthDate})> createCalls = [];
  int createResult = 2;
  ApiException? createError;
  Completer<void>? createGate;

  // update：記錄參數；updateGate、updateError 同 create
  final List<({int catID, String? name, DateTime? birthDate, bool clearBirthDate})> updateCalls = [];
  ApiException? updateError;
  Completer<void>? updateGate;

  // view：每次呼叫都建立新的 Completer（重試時會重新讀取）；
  // 測試以 viewCompleters.last 送出資料或錯誤，不完成時停在讀取中
  final List<int> viewCalls = [];
  final List<Completer<Cat>> viewCompleters = [];

  @override
  Future<Cat> view(int catID) {
    viewCalls.add(catID);

    final Completer<Cat> completer = Completer<Cat>();
    viewCompleters.add(completer);
    return completer.future;
  }

  @override
  Stream<Cat> watchView(int catID) {
    watchViewCalls.add(catID);

    final StreamController<Cat> controller = StreamController<Cat>();
    viewControllers.add(controller);
    return controller.stream;
  }

  @override
  Stream<List<Cat>> watchList({bool? isArchived}) {
    watchListCalls.add(isArchived);

    final StreamController<List<Cat>> controller = StreamController<List<Cat>>();
    listControllers.add(controller);
    return controller.stream;
  }

  @override
  Future<void> setArchived(int catID, {required bool isArchived}) async {
    setArchivedCalls.add((catID: catID, isArchived: isArchived));

    final ApiException? error = setArchivedError;
    if (error != null) throw error;
  }

  @override
  Future<void> delete(int catID) async {
    deleteCalls.add(catID);

    final ApiException? error = deleteError;
    if (error != null) throw error;
  }

  @override
  Future<int> create({required String name, DateTime? birthDate}) async {
    createCalls.add((name: name, birthDate: birthDate));

    final Completer<void>? gate = createGate;
    if (gate != null) await gate.future;

    final ApiException? error = createError;
    if (error != null) throw error;

    return createResult;
  }

  @override
  Future<void> update(int catID, {String? name, DateTime? birthDate, bool clearBirthDate = false}) async {
    updateCalls.add((catID: catID, name: name, birthDate: birthDate, clearBirthDate: clearBirthDate));

    final Completer<void>? gate = updateGate;
    if (gate != null) await gate.future;

    final ApiException? error = updateError;
    if (error != null) throw error;
  }
}
