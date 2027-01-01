import 'package:drift/drift.dart';

import './cats.dart';

import './converters/date_only_converter.dart';
export './converters/date_only_converter.dart';

import '../models/weight_record.dart';
export '../models/weight_record.dart';

@UseRowClass(WeightRecord)
class WeightRecords extends Table {
  late final wgtRecID = integer().autoIncrement()();
  late final catID = integer().references(Cats, #catID, onDelete: KeyAction.cascade)();
  late final Column<String> eventDate = text().map(const DateOnlyConverter()).check(isDateOnlyText(eventDate))();
  late final weightInGrams = integer()();
  late final note = text().nullable()();
}
