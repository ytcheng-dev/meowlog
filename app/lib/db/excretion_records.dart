import 'package:drift/drift.dart';

import './cats.dart';

import './converters/date_only_converter.dart';
export './converters/date_only_converter.dart';

import './converters/time_only_converter.dart';
export './converters/time_only_converter.dart';

import '../constants/excretion_type.dart';
export '../constants/excretion_type.dart';

import '../models/excretion_record.dart';
export '../models/excretion_record.dart';

@UseRowClass(ExcretionRecord)
class ExcretionRecords extends Table {
  late final excRecID = integer().autoIncrement()();
  late final catID = integer().references(Cats, #catID, onDelete: KeyAction.cascade)();
  late final Column<String> eventDate = text().map(const DateOnlyConverter()).check(isDateOnlyText(eventDate))();
  late final Column<String> eventTime = text().map(const TimeOnlyConverter()).nullable().check(isTimeOnlyText(eventTime))();
  late final Column<String> excretionType = textEnum<ExcretionType>().check(excretionType.isIn(ExcretionType.values.map((e) => e.name)))();
  late final Column<String> stoolGranuleOptText = text().nullable().check(excretionType.equals(ExcretionType.stool.name) | stoolGranuleOptText.isNull())();
  late final Column<String> stoolTexOptText = text().nullable().check(excretionType.equals(ExcretionType.stool.name) | stoolTexOptText.isNull())();
  late final Column<String> urineCondOptText = text().nullable().check(excretionType.equals(ExcretionType.urine.name) | urineCondOptText.isNull())();
  late final note = text().nullable()();
}