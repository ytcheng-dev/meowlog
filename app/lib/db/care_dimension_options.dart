import 'package:drift/drift.dart';

import './care_dimensions.dart';

import '../models/care_dimension_option.dart';
export '../models/care_dimension_option.dart';

@UseRowClass(CareDimensionOption)
class CareDimensionOptions extends Table {
  late final careDimOptID = integer().autoIncrement()();
  late final careDimID = integer().references(CareDimensions, #careDimID, onDelete: KeyAction.cascade)();
  late final optText = text()();
  late final sortOrder = integer()();
}