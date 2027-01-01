import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import './cat_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/constants/symptom_type.dart';
import 'package:meowlog/models/symptom_record.dart';

// 所屬的貓以 CatHelper.defaultCats 的 index 指定；日期以 yyyy-MM-dd 字串表示，因為 DateTime 無法放進 const
typedef SymptomRecordSeed = ({int catIndex, String eventDate, SymptomType symptomType, String? note});

// setDefaultData 寫入的貓與症狀紀錄的識別碼
typedef SymptomRecordDefaultIDs = ({List<int> catIDs, List<int> ids});

abstract final class SymptomRecordHelper {
  // 寫入順序和排序結果（eventDate 由新到舊，同一天 symRecID 由大到小）不同，排序結果是 [5, 2, 1, 6, 4, 7, 3, 0]
  static const List<SymptomRecordSeed> defaultSymptomRecords = [
      (catIndex: 1, eventDate: '2026-03-10', symptomType: SymptomType.vomiting, note: 'note1'),
      (catIndex: 0, eventDate: '2026-03-12', symptomType: SymptomType.other, note: null),
      (catIndex: 1, eventDate: '2026-03-12', symptomType: SymptomType.vomiting, note: null),
      (catIndex: 0, eventDate: '2026-03-10', symptomType: SymptomType.vomiting, note: 'note2'),
      (catIndex: 2, eventDate: '2026-03-11', symptomType: SymptomType.other, note: null),
      (catIndex: 0, eventDate: '2026-03-12', symptomType: SymptomType.vomiting, note: null),
      (catIndex: 1, eventDate: '2026-03-11', symptomType: SymptomType.other, note: 'note3'),
      (catIndex: 0, eventDate: '2026-03-10', symptomType: SymptomType.other, note: null),
    ];

  static DateTime toDate(String date) {
    return DateTime.parse(date);
  }

  static Future<SymptomRecord?> querySymptomRecord(AppDatabase db, int symRecID) {
    return (db.select(db.symptomRecords)..where((row) => row.symRecID.equals(symRecID))).getSingleOrNull();
  }

  static Future<int> insertSymptomRecord(AppDatabase db, {required int catID, required DateTime eventDate, required SymptomType symptomType, String? note}) {
    SymptomRecordsCompanion data = SymptomRecordsCompanion.insert(
                                      catID: catID,
                                      eventDate: eventDate,
                                      symptomType: symptomType,
                                      note: Value.absentIfNull(note)
                                    );

    return db.into(db.symptomRecords).insert(data);
  }

  static Future<void> updateSymptomRecord(AppDatabase db, int symRecID, {int? catID, DateTime? eventDate, SymptomType? symptomType, String? note}) {
    SymptomRecordsCompanion data = SymptomRecordsCompanion(
                                      catID: Value.absentIfNull(catID),
                                      eventDate: Value.absentIfNull(eventDate),
                                      symptomType: Value.absentIfNull(symptomType),
                                      note: Value.absentIfNull(note)
                                    );

    return (db.update(db.symptomRecords)..where((row) => row.symRecID.equals(symRecID))).write(data);
  }

  static Future<void> deleteSymptomRecord(AppDatabase db, int symRecID) {
    return (db.delete(db.symptomRecords)..where((row) => row.symRecID.equals(symRecID))).go();
  }

  static Future<SymptomRecordDefaultIDs> setDefaultData(AppDatabase db) async {
    final List<int> catIDs = await CatHelper.setDefaultData(db);
    List<int> ids = [];

    for (final SymptomRecordSeed data in defaultSymptomRecords) {
      int id = await insertSymptomRecord(db,
        catID: catIDs[data.catIndex],
        eventDate: toDate(data.eventDate),
        symptomType: data.symptomType,
        note: data.note
      );
      ids.add(id);
    }

    return (catIDs: catIDs, ids: ids);
  }

  static void expectASymptomRecord(SymptomRecord? res, {
    int? symRecID,
    int? catID,
    DateTime? eventDate,
    SymptomType? symptomType,
    String? note, bool? nullNote,
  }) {
    expect(res, isNotNull);

    if (res != null) {
      if (symRecID != null) {
        expect(res.symRecID, equals(symRecID));
      }

      if (catID != null) {
        expect(res.catID, equals(catID));
      }

      if (eventDate != null) {
        expect(res.eventDate, equals(eventDate));
      }

      if (symptomType != null) {
        expect(res.symptomType, equals(symptomType));
      }

      if (note != null) {
        expect(res.note, equals(note));
      }
      else if (nullNote != null && nullNote) {
        expect(res.note, isNull);
      }
    }
  }

  static void expectSymptomRecords(List<SymptomRecord> results, SymptomRecordDefaultIDs data, List<int> expectedIndexes) {
    expect(results.length, equals(expectedIndexes.length));

    for (final (index, res) in results.indexed) {
      final int targetIdx = expectedIndexes[index];
      final SymptomRecordSeed target = defaultSymptomRecords[targetIdx];

      SymptomRecordHelper.expectASymptomRecord(res,
        symRecID: data.ids[targetIdx],
        catID: data.catIDs[target.catIndex],
        eventDate: toDate(target.eventDate),
        symptomType: target.symptomType,
        note: target.note, nullNote: target.note == null
      );
    }
  }
}
