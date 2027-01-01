import 'package:drift/drift.dart';

import './converters/date_only_converter.dart';
export './converters/date_only_converter.dart';

import '../models/feed.dart';
export '../models/feed.dart';

@UseRowClass(Feed)
class Feeds extends Table {
  late final feedID = integer().autoIncrement()();
  late final foodName = text()();
  late final Column<String> startDate = text().map(const DateOnlyConverter()).nullable().check(isDateOnlyText(startDate))();
  late final Column<String> endDate = text().map(const DateOnlyConverter()).nullable().check(isDateOnlyText(endDate))();
  late final feedGranuleOptText = text().nullable()();
  late final note = text().nullable()();
}