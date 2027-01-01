import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../models/care_dimension_option.dart';

import './util/pagination.dart';

class CareDimensionOptionEntity {
  CareDimensionOptionEntity(this._db) :
    _table = _db.careDimensionOptions;

  final AppDatabase _db;
  final $CareDimensionOptionsTable _table;

  Future<CareDimensionOption?> query(int careDimOptID) {
    return _getQueryExpr(careDimOptID).getSingleOrNull();
  }

  Stream<CareDimensionOption?> watchQuery(int careDimOptID) {
    return _getQueryExpr(careDimOptID).watchSingleOrNull();
  }

  SimpleSelectStatement<$CareDimensionOptionsTable, CareDimensionOption> _getQueryExpr(int careDimOptID) {
    return _db.select(_table)
              ..where((row) => row.careDimOptID.equals(careDimOptID));
  }

  Future<List<CareDimensionOption>> list({int? careDimID, int? pageNo, int? pageSize}) {
    final sqlExpr = _getListExpr(careDimID: careDimID, pageNo: pageNo, pageSize: pageSize);

    return sqlExpr.get();
  }

  Stream<List<CareDimensionOption>> watchList({int? careDimID}) {
    final sqlExpr = _getListExpr(careDimID: careDimID);

    return sqlExpr.watch();
  }

  SimpleSelectStatement<$CareDimensionOptionsTable, CareDimensionOption> _getListExpr({int? careDimID, int? pageNo, int? pageSize}) {
    final sqlExpr = _db.select(_table);

    if (careDimID != null) {
      sqlExpr.where((row) => row.careDimID.equals(careDimID));
    }

    final page = toLimitOffset(pageNo: pageNo, pageSize: pageSize);
    if (page != null) {
      sqlExpr.limit(page.limit, offset: page.offset);
    }

    sqlExpr.orderBy([
      (row) => OrderingTerm.asc(row.sortOrder),
      (row) => OrderingTerm.asc(row.careDimOptID)
    ]);

    return sqlExpr;
  }

  Future<int> create({required int careDimID, required String optText, required int sortOrder}) {
    CareDimensionOptionsCompanion data = CareDimensionOptionsCompanion.insert(
                                            careDimID: careDimID,
                                            optText: optText,
                                            sortOrder: sortOrder
                                          );

    return _db.into(_table).insert(data);
  }

  Future<int> update(int careDimOptID, {String? optText, int? sortOrder}) {
    CareDimensionOptionsCompanion data = CareDimensionOptionsCompanion(
      optText: optText == null ? const Value.absent() : Value(optText),
      sortOrder: sortOrder == null ? const Value.absent() : Value(sortOrder)
    );

    return (_db.update(_table)..where((row) => row.careDimOptID.equals(careDimOptID))).write(data);
  }

  Future<int> delete(int careDimOptID) {
    return (_db.delete(_table)..where((row) => row.careDimOptID.equals(careDimOptID))).go();
  }
}
