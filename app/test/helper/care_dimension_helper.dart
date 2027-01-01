import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/constants/care_category.dart';
import 'package:meowlog/models/care_dimension.dart';

typedef CareDimensionSeed = ({CareCategory category, String code, String label});

abstract final class CareDimensionHelper {
  // code1 出現在 feed 與 excretion 兩個類別；feed 有 3 筆、excretion 有 2 筆
  static const List<CareDimensionSeed> defaultCareDimensions = [
      (category: CareCategory.feed, code: 'code1', label: 'label1'),
      (category: CareCategory.excretion, code: 'code1', label: 'label2'),
      (category: CareCategory.feed, code: 'code2', label: 'label3'),
      (category: CareCategory.water, code: 'code3', label: 'label4'),
      (category: CareCategory.excretion, code: 'code4', label: 'label5'),
      (category: CareCategory.feed, code: 'code5', label: 'label6'),
    ];

  static Future<CareDimension?> queryCareDimension(AppDatabase db, int careDimID) {
    return (db.select(db.careDimensions)..where((row) => row.careDimID.equals(careDimID))).getSingleOrNull();
  }

  static Future<int> insertCareDimension(AppDatabase db, {required CareCategory category, required String code, required String label}) {
    CareDimensionsCompanion data = CareDimensionsCompanion.insert(
                                      category: category,
                                      code: code,
                                      label: label
                                    );

    return db.into(db.careDimensions).insert(data);
  }

  static Future<void> updateCareDimension(AppDatabase db, int careDimID, {CareCategory? category, String? code, String? label}) {
    CareDimensionsCompanion data = CareDimensionsCompanion(
                                      category: Value.absentIfNull(category),
                                      code: Value.absentIfNull(code),
                                      label: Value.absentIfNull(label)
                                    );

    return (db.update(db.careDimensions)..where((row) => row.careDimID.equals(careDimID))).write(data);
  }

  static Future<void> deleteCareDimension(AppDatabase db, int careDimID) {
    return (db.delete(db.careDimensions)..where((row) => row.careDimID.equals(careDimID))).go();
  }

  // 資料庫建立時會寫入內建的面向，先全部刪除（選項由 cascade 一併刪除），測試只依賴這裡的預設資料
  static Future<List<int>> setDefaultData(AppDatabase db) async {
    await db.delete(db.careDimensions).go();

    List<int> ids = [];

    for (final CareDimensionSeed data in defaultCareDimensions) {
      int id = await insertCareDimension(db, category: data.category, code: data.code, label: data.label);
      ids.add(id);
    }

    return ids;
  }

  static void expectACareDimension(CareDimension? res, {int? careDimID, CareCategory? category, String? code, String? label}) {
    expect(res, isNotNull);

    if (res != null) {
      if (careDimID != null) {
        expect(res.careDimID, equals(careDimID));
      }

      if (category != null) {
        expect(res.category, equals(category));
      }

      if (code != null) {
        expect(res.code, equals(code));
      }

      if (label != null) {
        expect(res.label, equals(label));
      }
    }
  }

  static void expectCareDimensions(List<CareDimension> results, List<int> ids, List<int> expectedIndexes) {
    expect(results.length, equals(expectedIndexes.length));

    for (final (index, res) in results.indexed) {
      final int targetIdx = expectedIndexes[index];
      final CareDimensionSeed target = defaultCareDimensions[targetIdx];

      CareDimensionHelper.expectACareDimension(res, careDimID: ids[targetIdx], category: target.category, code: target.code, label: target.label);
    }
  }
}
