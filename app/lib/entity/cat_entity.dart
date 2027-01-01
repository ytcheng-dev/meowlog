import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../models/cat.dart';

import './util/pagination.dart';

class CatEntity {
  CatEntity(this._db) : 
    _table = _db.cats;

  final AppDatabase _db;
  final $CatsTable _table;

  Future<Cat?> query(int catID) {
    return _getQueryExpr(catID).getSingleOrNull();
  }

  Stream<Cat?> watchQuery(int catID) {
    return _getQueryExpr(catID).watchSingleOrNull();
  }

  SimpleSelectStatement<$CatsTable, Cat> _getQueryExpr(int catID) {
    return _db.select(_table)
              ..where((row) => row.catID.equals(catID));
  }

  Future<List<Cat>> list({bool? isArchived, int? pageNo, int? pageSize}) {
    final sqlExpr = _getListExpr(isArchived: isArchived, pageNo: pageNo, pageSize: pageSize);

    return sqlExpr.get();
  }

  Stream<List<Cat>> watchList({bool? isArchived}) {
    final sqlExpr = _getListExpr(isArchived: isArchived);

    return sqlExpr.watch();
  }

  SimpleSelectStatement<$CatsTable, Cat> _getListExpr({bool? isArchived, int? pageNo, int? pageSize}) {
    final sqlExpr = _db.select(_table);

    if (isArchived != null) {
      sqlExpr.where((row) => row.isArchived.equals(isArchived));
    }

    final page = toLimitOffset(pageNo: pageNo, pageSize: pageSize);
    if (page != null) {
      sqlExpr.limit(page.limit, offset: page.offset);
    }

    sqlExpr.orderBy([
      (row) => OrderingTerm.asc(row.catID)
    ]);

    return sqlExpr;
  }

  Future<int> create({required String name, DateTime? birthDate, bool? isArchived}) {
    CatsCompanion data = CatsCompanion.insert(
                            name: name, 
                            birthDate: Value.absentIfNull(birthDate), 
                            isArchived: Value.absentIfNull(isArchived)
                          );

    return _db.into(_table).insert(data);
  }

  Future<int> update(int catID, {String? name, DateTime? birthDate, bool clearBirthDate = false, bool? isArchived}) {
    CatsCompanion data = CatsCompanion(
      name: name == null ? const Value.absent() : Value(name),
      birthDate: birthDate == null ? (clearBirthDate ? const Value(null) : const Value.absent()) : Value(birthDate),
      isArchived: isArchived == null ? const Value.absent() : Value(isArchived)
    );

    return (_db.update(_table)..where((row) => row.catID.equals(catID))).write(data);
  }

  Future<int> delete(int catID) {
    return (_db.delete(_table)..where((row) => row.catID.equals(catID))).go();
  }
}