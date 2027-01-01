import 'package:drift/drift.dart';

import './cats.dart';
import './feeds.dart';

import '../models/feed_acceptance.dart';
export '../models/feed_acceptance.dart';

@UseRowClass(FeedAcceptance)
class FeedAcceptances extends Table {
  late final feedAcptID = integer().autoIncrement()();
  late final feedID = integer().references(Feeds, #feedID, onDelete: KeyAction.cascade)();
  late final catID = integer().references(Cats, #catID, onDelete: KeyAction.cascade)();
  late final acceptanceOptText = text().nullable()();
  late final note = text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [{feedID, catID}];
}
