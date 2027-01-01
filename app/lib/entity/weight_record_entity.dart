import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../db/converters/date_only_converter.dart';
import '../models/weight_record.dart';

import './util/pagination.dart';

class WeightRecordEntity {
  WeightRecordEntity(this._db) :
    _table = _db.weightRecords;

  final AppDatabase _db;
  final $WeightRecordsTable _table;

  Future<WeightRecord?> query(int wgtRecID) {
    return _getQueryExpr(wgtRecID).getSingleOrNull();
  }

  Stream<WeightRecord?> watchQuery(int wgtRecID) {
    return _getQueryExpr(wgtRecID).watchSingleOrNull();
  }

  SimpleSelectStatement<$WeightRecordsTable, WeightRecord> _getQueryExpr(int wgtRecID) {
    return _db.select(_table)
              ..where((row) => row.wgtRecID.equals(wgtRecID));
  }

  Future<List<WeightRecord>> list({int? catID, DateTime? eventDateFrom, DateTime? eventDateTo, int? pageNo, int? pageSize}) {
    final sqlExpr = _getListExpr(catID: catID, eventDateFrom: eventDateFrom, eventDateTo: eventDateTo, pageNo: pageNo, pageSize: pageSize);

    return sqlExpr.get();
  }

  Stream<List<WeightRecord>> watchList({int? catID, DateTime? eventDateFrom, DateTime? eventDateTo}) {
    final sqlExpr = _getListExpr(catID: catID, eventDateFrom: eventDateFrom, eventDateTo: eventDateTo);

    return sqlExpr.watch();
  }

  SimpleSelectStatement<$WeightRecordsTable, WeightRecord> _getListExpr({int? catID, DateTime? eventDateFrom, DateTime? eventDateTo, int? pageNo, int? pageSize}) {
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

    final page = toLimitOffset(pageNo: pageNo, pageSize: pageSize);
    if (page != null) {
      sqlExpr.limit(page.limit, offset: page.offset);
    }

    sqlExpr.orderBy([
      (row) => OrderingTerm.desc(row.eventDate),
      (row) => OrderingTerm.desc(row.wgtRecID)
    ]);

    return sqlExpr;
  }

  Future<int> create({required int catID, required DateTime eventDate, required int weightInGrams, String? note}) {
    WeightRecordsCompanion data = WeightRecordsCompanion.insert(
                                    catID: catID,
                                    eventDate: eventDate,
                                    weightInGrams: weightInGrams,
                                    note: Value.absentIfNull(note)
                                  );

    return _db.into(_table).insert(data);
  }

  Future<int> update(int wgtRecID, {DateTime? eventDate, int? weightInGrams, String? note, bool clearNote = false}) {
    WeightRecordsCompanion data = WeightRecordsCompanion(
      eventDate: eventDate == null ? const Value.absent() : Value(eventDate),
      weightInGrams: weightInGrams == null ? const Value.absent() : Value(weightInGrams),
      note: note == null ? (clearNote ? const Value(null) : const Value.absent()) : Value(note)
    );

    return (_db.update(_table)..where((row) => row.wgtRecID.equals(wgtRecID))).write(data);
  }

  Future<int> delete(int wgtRecID) {
    return (_db.delete(_table)..where((row) => row.wgtRecID.equals(wgtRecID))).go();
  }
}
