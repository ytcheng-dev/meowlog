import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../models/feed_acceptance.dart';

import './util/pagination.dart';

class FeedAcceptanceEntity {
  FeedAcceptanceEntity(this._db) :
    _table = _db.feedAcceptances;

  final AppDatabase _db;
  final $FeedAcceptancesTable _table;

  Future<FeedAcceptance?> query(int feedAcptID) {
    return _getQueryExpr(feedAcptID).getSingleOrNull();
  }

  Stream<FeedAcceptance?> watchQuery(int feedAcptID) {
    return _getQueryExpr(feedAcptID).watchSingleOrNull();
  }

  SimpleSelectStatement<$FeedAcceptancesTable, FeedAcceptance> _getQueryExpr(int feedAcptID) {
    return _db.select(_table)
              ..where((row) => row.feedAcptID.equals(feedAcptID));
  }

  Future<List<FeedAcceptance>> list({int? feedID, int? catID, int? pageNo, int? pageSize}) {
    final sqlExpr = _getListExpr(feedID: feedID, catID: catID, pageNo: pageNo, pageSize: pageSize);

    return sqlExpr.get();
  }

  Stream<List<FeedAcceptance>> watchList({int? feedID, int? catID}) {
    final sqlExpr = _getListExpr(feedID: feedID, catID: catID);

    return sqlExpr.watch();
  }

  SimpleSelectStatement<$FeedAcceptancesTable, FeedAcceptance> _getListExpr({int? feedID, int? catID, int? pageNo, int? pageSize}) {
    final sqlExpr = _db.select(_table);

    if (feedID != null) {
      sqlExpr.where((row) => row.feedID.equals(feedID));
    }

    if (catID != null) {
      sqlExpr.where((row) => row.catID.equals(catID));
    }

    final page = toLimitOffset(pageNo: pageNo, pageSize: pageSize);
    if (page != null) {
      sqlExpr.limit(page.limit, offset: page.offset);
    }

    sqlExpr.orderBy([
      (row) => OrderingTerm.asc(row.feedID),
      (row) => OrderingTerm.asc(row.catID)
    ]);

    return sqlExpr;
  }

  Future<int> create({required int feedID, required int catID, String? acceptanceOptText, String? note}) {
    FeedAcceptancesCompanion data = FeedAcceptancesCompanion.insert(
                                      feedID: feedID,
                                      catID: catID,
                                      acceptanceOptText: Value.absentIfNull(acceptanceOptText),
                                      note: Value.absentIfNull(note)
                                    );

    return _db.into(_table).insert(data);
  }

  Future<int> update(int feedAcptID, {
    String? acceptanceOptText, bool clearAcceptanceOptText = false,
    String? note, bool clearNote = false,
  }) {
    FeedAcceptancesCompanion data = FeedAcceptancesCompanion(
      acceptanceOptText: acceptanceOptText == null ? (clearAcceptanceOptText ? const Value(null) : const Value.absent()) : Value(acceptanceOptText),
      note: note == null ? (clearNote ? const Value(null) : const Value.absent()) : Value(note)
    );

    return (_db.update(_table)..where((row) => row.feedAcptID.equals(feedAcptID))).write(data);
  }

  Future<int> delete(int feedAcptID) {
    return (_db.delete(_table)..where((row) => row.feedAcptID.equals(feedAcptID))).go();
  }
}
