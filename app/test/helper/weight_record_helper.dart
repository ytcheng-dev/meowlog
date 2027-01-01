import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import './cat_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/weight_record.dart';

// 所屬的貓以 CatHelper.defaultCats 的 index 指定；日期以 yyyy-MM-dd 字串表示，因為 DateTime 無法放進 const
typedef WeightRecordSeed = ({int catIndex, String eventDate, int weightInGrams, String? note});

// setDefaultData 寫入的貓與體重紀錄的識別碼
typedef WeightRecordDefaultIDs = ({List<int> catIDs, List<int> ids});

abstract final class WeightRecordHelper {
  // 寫入順序和排序結果（eventDate 由新到舊，同一天 wgtRecID 由大到小）不同
  // 排序結果：[5, 2, 1, 6, 4, 7, 3, 0]
  //   2026-03-12：5, 2, 1
  //   2026-03-11：6, 4
  //   2026-03-10：7, 3, 0
  // 依貓：第 0 隻 [5, 1, 7, 3]、第 1 隻 [2, 6, 0]、第 2 隻 [4]
  static const List<WeightRecordSeed> defaultWeightRecords = [
      (catIndex: 1, eventDate: '2026-03-10', weightInGrams: 4200, note: 'note1'),
      (catIndex: 0, eventDate: '2026-03-12', weightInGrams: 3800, note: null),
      (catIndex: 1, eventDate: '2026-03-12', weightInGrams: 4250, note: null),
      (catIndex: 0, eventDate: '2026-03-10', weightInGrams: 3750, note: 'note2'),
      (catIndex: 2, eventDate: '2026-03-11', weightInGrams: 5100, note: null),
      (catIndex: 0, eventDate: '2026-03-12', weightInGrams: 3820, note: null),
      (catIndex: 1, eventDate: '2026-03-11', weightInGrams: 4230, note: 'note3'),
      (catIndex: 0, eventDate: '2026-03-10', weightInGrams: 3760, note: null),
    ];

  static DateTime toDate(String date) {
    return DateTime.parse(date);
  }

  static Future<WeightRecord?> queryWeightRecord(AppDatabase db, int wgtRecID) {
    return (db.select(db.weightRecords)..where((row) => row.wgtRecID.equals(wgtRecID))).getSingleOrNull();
  }

  static Future<int> insertWeightRecord(AppDatabase db, {required int catID, required DateTime eventDate, required int weightInGrams, String? note}) {
    WeightRecordsCompanion data = WeightRecordsCompanion.insert(
                                    catID: catID,
                                    eventDate: eventDate,
                                    weightInGrams: weightInGrams,
                                    note: Value.absentIfNull(note)
                                  );

    return db.into(db.weightRecords).insert(data);
  }

  static Future<void> updateWeightRecord(AppDatabase db, int wgtRecID, {int? catID, DateTime? eventDate, int? weightInGrams, String? note}) {
    WeightRecordsCompanion data = WeightRecordsCompanion(
                                    catID: Value.absentIfNull(catID),
                                    eventDate: Value.absentIfNull(eventDate),
                                    weightInGrams: Value.absentIfNull(weightInGrams),
                                    note: Value.absentIfNull(note)
                                  );

    return (db.update(db.weightRecords)..where((row) => row.wgtRecID.equals(wgtRecID))).write(data);
  }

  static Future<void> deleteWeightRecord(AppDatabase db, int wgtRecID) {
    return (db.delete(db.weightRecords)..where((row) => row.wgtRecID.equals(wgtRecID))).go();
  }

  static Future<WeightRecordDefaultIDs> setDefaultData(AppDatabase db) async {
    final List<int> catIDs = await CatHelper.setDefaultData(db);
    List<int> ids = [];

    for (final WeightRecordSeed data in defaultWeightRecords) {
      int id = await insertWeightRecord(db,
        catID: catIDs[data.catIndex],
        eventDate: toDate(data.eventDate),
        weightInGrams: data.weightInGrams,
        note: data.note
      );
      ids.add(id);
    }

    return (catIDs: catIDs, ids: ids);
  }

  static void expectAWeightRecord(WeightRecord? res, {
    int? wgtRecID,
    int? catID,
    DateTime? eventDate,
    int? weightInGrams,
    String? note, bool? nullNote,
  }) {
    expect(res, isNotNull);

    if (res != null) {
      if (wgtRecID != null) {
        expect(res.wgtRecID, equals(wgtRecID));
      }

      if (catID != null) {
        expect(res.catID, equals(catID));
      }

      if (eventDate != null) {
        expect(res.eventDate, equals(eventDate));
      }

      if (weightInGrams != null) {
        expect(res.weightInGrams, equals(weightInGrams));
      }

      if (note != null) {
        expect(res.note, equals(note));
      }
      else if (nullNote != null && nullNote) {
        expect(res.note, isNull);
      }
    }
  }

  static void expectWeightRecords(List<WeightRecord> results, WeightRecordDefaultIDs data, List<int> expectedIndexes) {
    expect(results.length, equals(expectedIndexes.length));

    for (final (index, res) in results.indexed) {
      final int targetIdx = expectedIndexes[index];
      final WeightRecordSeed target = defaultWeightRecords[targetIdx];

      WeightRecordHelper.expectAWeightRecord(res,
        wgtRecID: data.ids[targetIdx],
        catID: data.catIDs[target.catIndex],
        eventDate: toDate(target.eventDate),
        weightInGrams: target.weightInGrams,
        note: target.note, nullNote: target.note == null
      );
    }
  }
}
