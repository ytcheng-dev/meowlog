import 'dart:async';

import 'package:meowlog/api/care_dimension_api.dart';
import 'package:meowlog/constants/care_category.dart';
import 'package:meowlog/constants/care_dimension_code.dart';
import 'package:meowlog/models/care_dimension.dart';
import 'package:meowlog/models/care_dimension_option.dart';

// 畫面測試用的假 CareDimensionApi（畫面實作規範第 5 段）
class FakeCareDimensionApi implements CareDimensionApi {
  // list：記錄參數；listGate 不是 null 時，等它完成才回應（測試讀取中的狀態）；
  // listError 不是 null 時拋出，否則回傳 listResultsByCode[code]，沒有這個 code 時回傳空列表。
  // 預設是接受度與飼料顆粒大小的面向，careDimID 照內建資料的順序
  final List<({CareCategory? category, String? code})> listCalls = [];
  final Map<String, List<CareDimension>> listResultsByCode = {
    CareDimensionCode.feedAcceptance: [
      CareDimension(careDimID: 1, category: CareCategory.feed, code: CareDimensionCode.feedAcceptance, label: '接受度')
    ],
    CareDimensionCode.feedGranuleSize: [
      CareDimension(careDimID: 2, category: CareCategory.feed, code: CareDimensionCode.feedGranuleSize, label: '飼料顆粒大小')
    ]
  };
  ApiException? listError;
  Completer<void>? listGate;

  // listOptions：記錄參數；listOptionsError 不是 null 時拋出，否則回傳 listOptionsResultsByID[careDimID]，沒有時回傳空列表。
  // 預設是接受度與飼料顆粒大小的內建選項，已依 sortOrder 排好（和 api 相同）
  final List<int> listOptionsCalls = [];
  final Map<int, List<CareDimensionOption>> listOptionsResultsByID = {
    1: [
      CareDimensionOption(careDimOptID: 1, careDimID: 1, optText: '超級不愛', sortOrder: 1),
      CareDimensionOption(careDimOptID: 2, careDimID: 1, optText: '不愛', sortOrder: 2),
      CareDimensionOption(careDimOptID: 3, careDimID: 1, optText: '普通', sortOrder: 3),
      CareDimensionOption(careDimOptID: 4, careDimID: 1, optText: '喜歡', sortOrder: 4)
    ],
    2: [
      CareDimensionOption(careDimOptID: 5, careDimID: 2, optText: '大', sortOrder: 1),
      CareDimensionOption(careDimOptID: 6, careDimID: 2, optText: '中', sortOrder: 2),
      CareDimensionOption(careDimOptID: 7, careDimID: 2, optText: '小', sortOrder: 3)
    ]
  };
  ApiException? listOptionsError;

  @override
  Future<List<CareDimension>> list({CareCategory? category, String? code, int? pageNo, int? pageSize}) async {
    listCalls.add((category: category, code: code));

    final Completer<void>? gate = listGate;
    if (gate != null) await gate.future;

    final ApiException? error = listError;
    if (error != null) throw error;

    return listResultsByCode[code] ?? [];
  }

  @override
  Future<List<CareDimensionOption>> listOptions(int careDimID, {int? pageNo, int? pageSize}) async {
    listOptionsCalls.add(careDimID);

    final ApiException? error = listOptionsError;
    if (error != null) throw error;

    return listOptionsResultsByID[careDimID] ?? [];
  }
}
