import 'package:drift/drift.dart';

import '../constants/care_category.dart';
export '../constants/care_category.dart';

import '../models/care_dimension.dart';
export '../models/care_dimension.dart';

@UseRowClass(CareDimension)
class CareDimensions extends Table {
  late final careDimID = integer().autoIncrement()();   // 主鍵
  late final Column<String> category = textEnum<CareCategory>()     // 照護類別
                                        .check(category.isIn(CareCategory.values.map((e) => e.name)))();
  late final code = text()();       // 代碼
  late final label = text()();      // 顯示名稱

  @override
  List<Set<Column>> get uniqueKeys => [{category, code}];
}