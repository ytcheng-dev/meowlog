import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../db/converters/date_only_converter.dart';
import '../models/feed.dart';

import './util/pagination.dart';

class FeedEntity {
  FeedEntity(this._db) :
    _table = _db.feeds;

  final AppDatabase _db;
  final $FeedsTable _table;

  Future<Feed?> query(int feedID) {
    return _getQueryExpr(feedID).getSingleOrNull();
  }

  Stream<Feed?> watchQuery(int feedID) {
    return _getQueryExpr(feedID).watchSingleOrNull();
  }

  SimpleSelectStatement<$FeedsTable, Feed> _getQueryExpr(int feedID) {
    return _db.select(_table)
              ..where((row) => row.feedID.equals(feedID));
  }

  Future<List<Feed>> list({bool? hasStartDate, bool? hasEndDate, DateTime? startDateTo, int? pageNo, int? pageSize}) {
    final sqlExpr = _getListExpr(hasStartDate: hasStartDate, hasEndDate: hasEndDate, startDateTo: startDateTo, pageNo: pageNo, pageSize: pageSize);

    return sqlExpr.get();
  }

  Stream<List<Feed>> watchList({bool? hasStartDate, bool? hasEndDate, DateTime? startDateTo}) {
    final sqlExpr = _getListExpr(hasStartDate: hasStartDate, hasEndDate: hasEndDate, startDateTo: startDateTo);

    return sqlExpr.watch();
  }

  SimpleSelectStatement<$FeedsTable, Feed> _getListExpr({bool? hasStartDate, bool? hasEndDate, DateTime? startDateTo, int? pageNo, int? pageSize}) {
    final sqlExpr = _db.select(_table);

    if (hasStartDate != null) {
      sqlExpr.where((row) => hasStartDate ? row.startDate.isNotNull() : row.startDate.isNull());
    }

    if (hasEndDate != null) {
      sqlExpr.where((row) => hasEndDate ? row.endDate.isNotNull() : row.endDate.isNull());
    }

    if (startDateTo != null) {
      // 資料庫存的是固定長度的 yyyy-MM-dd，字串的順序就是日期的順序
      final String startDateToText = const DateOnlyConverter().toSql(startDateTo);
      sqlExpr.where((row) => row.startDate.isSmallerOrEqualValue(startDateToText));
    }

    final page = toLimitOffset(pageNo: pageNo, pageSize: pageSize);
    if (page != null) {
      sqlExpr.limit(page.limit, offset: page.offset);
    }

    sqlExpr.orderBy([
      (row) => OrderingTerm.desc(row.startDate, nulls: NullsOrder.last),
      (row) => OrderingTerm.desc(row.feedID)
    ]);

    return sqlExpr;
  }

  Future<int> create({required String foodName, DateTime? startDate, DateTime? endDate, String? feedGranuleOptText, String? note}) {
    FeedsCompanion data = FeedsCompanion.insert(
                            foodName: foodName,
                            startDate: Value.absentIfNull(startDate),
                            endDate: Value.absentIfNull(endDate),
                            feedGranuleOptText: Value.absentIfNull(feedGranuleOptText),
                            note: Value.absentIfNull(note)
                          );

    return _db.into(_table).insert(data);
  }

  Future<int> update(int feedID, {
    String? foodName,
    DateTime? startDate, bool clearStartDate = false,
    DateTime? endDate, bool clearEndDate = false,
    String? feedGranuleOptText, bool clearFeedGranuleOptText = false,
    String? note, bool clearNote = false,
  }) {
    FeedsCompanion data = FeedsCompanion(
      foodName: foodName == null ? const Value.absent() : Value(foodName),
      startDate: startDate == null ? (clearStartDate ? const Value(null) : const Value.absent()) : Value(startDate),
      endDate: endDate == null ? (clearEndDate ? const Value(null) : const Value.absent()) : Value(endDate),
      feedGranuleOptText: feedGranuleOptText == null ? (clearFeedGranuleOptText ? const Value(null) : const Value.absent()) : Value(feedGranuleOptText),
      note: note == null ? (clearNote ? const Value(null) : const Value.absent()) : Value(note)
    );

    return (_db.update(_table)..where((row) => row.feedID.equals(feedID))).write(data);
  }

  Future<int> delete(int feedID) {
    return (_db.delete(_table)..where((row) => row.feedID.equals(feedID))).go();
  }
}
