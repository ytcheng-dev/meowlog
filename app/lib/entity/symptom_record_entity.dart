import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../db/converters/date_only_converter.dart';
import '../constants/symptom_type.dart';
import '../models/symptom_record.dart';

import './util/pagination.dart';

class SymptomRecordEntity {
  SymptomRecordEntity(this._db) :
    _table = _db.symptomRecords;

  final AppDatabase _db;
  final $SymptomRecordsTable _table;

  Future<SymptomRecord?> query(int symRecID) {
    return _getQueryExpr(symRecID).getSingleOrNull();
  }

  Stream<SymptomRecord?> watchQuery(int symRecID) {
    return _getQueryExpr(symRecID).watchSingleOrNull();
  }

  SimpleSelectStatement<$SymptomRecordsTable, SymptomRecord> _getQueryExpr(int symRecID) {
    return _db.select(_table)
              ..where((row) => row.symRecID.equals(symRecID));
  }

  Future<List<SymptomRecord>> list({int? catID, DateTime? eventDateFrom, DateTime? eventDateTo, SymptomType? symptomType, int? pageNo, int? pageSize}) {
    final sqlExpr = _getListExpr(catID: catID, eventDateFrom: eventDateFrom, eventDateTo: eventDateTo, symptomType: symptomType, pageNo: pageNo, pageSize: pageSize);

    return sqlExpr.get();
  }

  Stream<List<SymptomRecord>> watchList({int? catID, DateTime? eventDateFrom, DateTime? eventDateTo, SymptomType? symptomType}) {
    final sqlExpr = _getListExpr(catID: catID, eventDateFrom: eventDateFrom, eventDateTo: eventDateTo, symptomType: symptomType);

    return sqlExpr.watch();
  }

  SimpleSelectStatement<$SymptomRecordsTable, SymptomRecord> _getListExpr({int? catID, DateTime? eventDateFrom, DateTime? eventDateTo, SymptomType? symptomType, int? pageNo, int? pageSize}) {
    final sqlExpr = _db.select(_table);

    if (catID != null) {
      sqlExpr.where((row) => row.catID.equals(catID));
    }

    if (eventDateFrom != null) {
      // 資料庫存的是固定長度的 yyyy-MM-dd，字串的順序就是日期的順序
      final String eventDateFromText = const DateOnlyConverter().toSql(eventDateFrom);
      sqlExpr.where((row) => row.eventDate.isBiggerOrEqualValue(eventDateFromText));
    }

    if (eventDateTo != null) {
      final String eventDateToText = const DateOnlyConverter().toSql(eventDateTo);
      sqlExpr.where((row) => row.eventDate.isSmallerOrEqualValue(eventDateToText));
    }

    if (symptomType != null) {
      sqlExpr.where((row) => row.symptomType.equalsValue(symptomType));
    }

    final page = toLimitOffset(pageNo: pageNo, pageSize: pageSize);
    if (page != null) {
      sqlExpr.limit(page.limit, offset: page.offset);
    }

    sqlExpr.orderBy([
      (row) => OrderingTerm.desc(row.eventDate),
      (row) => OrderingTerm.desc(row.symRecID)
    ]);

    return sqlExpr;
  }

  Future<int> create({required int catID, required DateTime eventDate, required SymptomType symptomType, String? note}) {
    SymptomRecordsCompanion data = SymptomRecordsCompanion.insert(
                                      catID: catID,
                                      eventDate: eventDate,
                                      symptomType: symptomType,
                                      note: Value.absentIfNull(note)
                                    );

    return _db.into(_table).insert(data);
  }

  Future<int> update(int symRecID, {DateTime? eventDate, SymptomType? symptomType, String? note, bool clearNote = false}) {
    SymptomRecordsCompanion data = SymptomRecordsCompanion(
      eventDate: eventDate == null ? const Value.absent() : Value(eventDate),
      symptomType: symptomType == null ? const Value.absent() : Value(symptomType),
      note: note == null ? (clearNote ? const Value(null) : const Value.absent()) : Value(note)
    );

    return (_db.update(_table)..where((row) => row.symRecID.equals(symRecID))).write(data);
  }

  Future<int> delete(int symRecID) {
    return (_db.delete(_table)..where((row) => row.symRecID.equals(symRecID))).go();
  }
}
