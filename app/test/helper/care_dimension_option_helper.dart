import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import './care_dimension_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/care_dimension_option.dart';

// 所屬的面向以 CareDimensionHelper.defaultCareDimensions 的 index 指定
typedef CareDimensionOptionSeed = ({int careDimIndex, String optText, int sortOrder});

// setDefaultData 寫入的面向與選項的識別碼
typedef CareDimensionOptionDefaultIDs = ({List<int> careDimIDs, List<int> ids});

abstract final class CareDimensionOptionHelper {
  // 面向 0 有 4 筆、面向 1 有 3 筆，面向 2 以後沒有選項
  // 寫入順序和排序結果（sortOrder、careDimOptID 由小到大）不同，排序結果是 [2, 4, 1, 3, 5, 6, 0]
  // sortOrder = 1 有 4 筆（1、3、5、6），驗證第二排序
  static const List<CareDimensionOptionSeed> defaultCareDimensionOptions = [
      (careDimIndex: 0, optText: 'opt1', sortOrder: 2),
      (careDimIndex: 1, optText: 'opt2', sortOrder: 1),
      (careDimIndex: 0, optText: 'opt3', sortOrder: 0),
      (careDimIndex: 0, optText: 'opt4', sortOrder: 1),
      (careDimIndex: 1, optText: 'opt5', sortOrder: 0),
      (careDimIndex: 0, optText: 'opt6', sortOrder: 1),
      (careDimIndex: 1, optText: 'opt7', sortOrder: 1),
    ];

  static Future<CareDimensionOption?> queryCareDimensionOption(AppDatabase db, int careDimOptID) {
    return (db.select(db.careDimensionOptions)..where((row) => row.careDimOptID.equals(careDimOptID))).getSingleOrNull();
  }

  static Future<int> insertCareDimensionOption(AppDatabase db, {required int careDimID, required String optText, required int sortOrder}) {
    CareDimensionOptionsCompanion data = CareDimensionOptionsCompanion.insert(
                                            careDimID: careDimID,
                                            optText: optText,
                                            sortOrder: sortOrder
                                          );

    return db.into(db.careDimensionOptions).insert(data);
  }

  static Future<void> updateCareDimensionOption(AppDatabase db, int careDimOptID, {String? optText, int? sortOrder}) {
    CareDimensionOptionsCompanion data = CareDimensionOptionsCompanion(
                                            optText: Value.absentIfNull(optText),
                                            sortOrder: Value.absentIfNull(sortOrder)
                                          );

    return (db.update(db.careDimensionOptions)..where((row) => row.careDimOptID.equals(careDimOptID))).write(data);
  }

  static Future<void> deleteCareDimensionOption(AppDatabase db, int careDimOptID) {
    return (db.delete(db.careDimensionOptions)..where((row) => row.careDimOptID.equals(careDimOptID))).go();
  }

  // CareDimensionHelper.setDefaultData 會先刪除內建的面向（選項由 cascade 一併刪除），再寫入測試用的面向
  static Future<CareDimensionOptionDefaultIDs> setDefaultData(AppDatabase db) async {
    final List<int> careDimIDs = await CareDimensionHelper.setDefaultData(db);
    List<int> ids = [];

    for (final CareDimensionOptionSeed data in defaultCareDimensionOptions) {
      int id = await insertCareDimensionOption(db,
        careDimID: careDimIDs[data.careDimIndex],
        optText: data.optText,
        sortOrder: data.sortOrder
      );
      ids.add(id);
    }

    return (careDimIDs: careDimIDs, ids: ids);
  }

  static void expectACareDimensionOption(CareDimensionOption? res, {int? careDimOptID, int? careDimID, String? optText, int? sortOrder}) {
    expect(res, isNotNull);

    if (res != null) {
      if (careDimOptID != null) {
        expect(res.careDimOptID, equals(careDimOptID));
      }

      if (careDimID != null) {
        expect(res.careDimID, equals(careDimID));
      }

      if (optText != null) {
        expect(res.optText, equals(optText));
      }

      if (sortOrder != null) {
        expect(res.sortOrder, equals(sortOrder));
      }
    }
  }

  static void expectCareDimensionOptions(List<CareDimensionOption> results, CareDimensionOptionDefaultIDs data, List<int> expectedIndexes) {
    expect(results.length, equals(expectedIndexes.length));

    for (final (index, res) in results.indexed) {
      final int targetIdx = expectedIndexes[index];
      final CareDimensionOptionSeed target = defaultCareDimensionOptions[targetIdx];

      CareDimensionOptionHelper.expectACareDimensionOption(res,
        careDimOptID: data.ids[targetIdx],
        careDimID: data.careDimIDs[target.careDimIndex],
        optText: target.optText,
        sortOrder: target.sortOrder
      );
    }
  }
}
