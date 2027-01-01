import 'package:drift/drift.dart';

import './cats.dart';

import './converters/date_only_converter.dart';
export './converters/date_only_converter.dart';

import '../constants/symptom_type.dart';
export '../constants/symptom_type.dart';

import '../models/symptom_record.dart';
export '../models/symptom_record.dart';

@UseRowClass(SymptomRecord)
class SymptomRecords extends Table {
  late final symRecID = integer().autoIncrement()();
  late final catID = integer().references(Cats, #catID, onDelete: KeyAction.cascade)();
  late final Column<String> eventDate = text().map(const DateOnlyConverter()).check(isDateOnlyText(eventDate))();
  late final Column<String> symptomType = textEnum<SymptomType>().check(symptomType.isIn(SymptomType.values.map((e) => e.name)))();
  late final note = text().nullable()();
}