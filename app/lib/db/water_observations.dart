import 'package:drift/drift.dart';

import './cats.dart';

import './converters/date_only_converter.dart';
export './converters/date_only_converter.dart';

import '../models/water_observation.dart';
export '../models/water_observation.dart';

@UseRowClass(WaterObservation)
class WaterObservations extends Table {
  late final waterObsID = integer().autoIncrement()();
  late final catID = integer().references(Cats, #catID, onDelete: KeyAction.cascade)();
  late final Column<String> eventDate = text().map(const DateOnlyConverter()).check(isDateOnlyText(eventDate))();
  late final waterLevelOptText = text()();
  late final note = text().nullable()();
}
