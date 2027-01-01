import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../constants/care_category.dart';
import '../models/care_dimension.dart';

import './util/pagination.dart';

class CareDimensionEntity {
  CareDimensionEntity(this._db) :
    _table = _db.careDimensions;

  final AppDatabase _db;
  final $CareDimensionsTable _table;

  Future<CareDimension?> query(int careDimID) {
    return _getQueryExpr(careDimID).getSingleOrNull();
  }

  Stream<CareDimension?> watchQuery(int careDimID) {
    return _getQueryExpr(careDimID).watchSingleOrNull();
  }

  SimpleSelectStatement<$CareDimensionsTable, CareDimension> _getQueryExpr(int careDimID) {
    return _db.select(_table)
              ..where((row) => row.careDimID.equals(careDimID));
  }

  Future<List<CareDimension>> list({CareCategory? category, String? code, int? pageNo, int? pageSize}) {
    final sqlExpr = _getListExpr(category: category, code: code, pageNo: pageNo, pageSize: pageSize);

    return sqlExpr.get();
  }

  Stream<List<CareDimension>> watchList({CareCategory? category, String? code}) {
    final sqlExpr = _getListExpr(category: category, code: code);

    return sqlExpr.watch();
  }

  SimpleSelectStatement<$CareDimensionsTable, CareDimension> _getListExpr({CareCategory? category, String? code, int? pageNo, int? pageSize}) {
    final sqlExpr = _db.select(_table);

    if (category != null) {
      sqlExpr.where((row) => row.category.equalsValue(category));
    }

    if (code != null) {
      sqlExpr.where((row) => row.code.equals(code));
    }

    final page = toLimitOffset(pageNo: pageNo, pageSize: pageSize);
    if (page != null) {
      sqlExpr.limit(page.limit, offset: page.offset);
    }

    sqlExpr.orderBy([
      (row) => OrderingTerm.asc(row.careDimID)
    ]);

    return sqlExpr;
  }
}
