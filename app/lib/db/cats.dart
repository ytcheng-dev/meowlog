import 'package:drift/drift.dart';

import './converters/date_only_converter.dart';
export './converters/date_only_converter.dart';

import '../models/cat.dart';
export '../models/cat.dart';

@UseRowClass(Cat)
class Cats extends Table {
  late final catID = integer().autoIncrement()();
  late final name = text()();
  late final Column<String> birthDate = text().map(const DateOnlyConverter()).nullable().check(isDateOnlyText(birthDate))();
  late final isArchived = boolean().withDefault(const Constant(false))();
}