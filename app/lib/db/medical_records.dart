import 'package:drift/drift.dart';

import './cats.dart';

import './converters/date_only_converter.dart';
export './converters/date_only_converter.dart';

import '../models/medical_record.dart';
export '../models/medical_record.dart';

@UseRowClass(MedicalRecord)
class MedicalRecords extends Table {
  late final medRecID = integer().autoIncrement()();
  late final catID = integer().references(Cats, #catID, onDelete: KeyAction.cascade)();
  late final Column<String> eventDate = text().map(const DateOnlyConverter()).check(isDateOnlyText(eventDate))();
  late final reason = text()();
  late final costAmount = integer().nullable()();
  late final note = text().nullable()();
}
