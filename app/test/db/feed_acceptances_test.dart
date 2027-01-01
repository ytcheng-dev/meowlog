import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/feed_acceptance.dart';

void main() {
  group('db/feed_acceptances', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    AppDatabase getDB() {
      return db;
    }

    testAutoIncrementKey(getDB);
    testFeedID(getDB);
    testCatID(getDB);
    testAcceptanceOptText(getDB);
    testNote(getDB);
    testUniqueFeedCat(getDB);
  });
}

Future<int> insertCat(AppDatabase db) {
  return db.into(db.cats).insert(CatsCompanion.insert(name: 'testCat'));
}

Future<int> insertFeed(AppDatabase db) {
  return db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'testFood'));
}

Future<FeedAcceptance> getFeedAcceptance(AppDatabase db, int feedAcptID) {
  return (db.select(db.feedAcceptances)..where((row) => row.feedAcptID.equals(feedAcptID))).getSingle();
}

void testAutoIncrementKey(AppDatabase Function() getDB) {
  test('check auto increment', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);
    int firstCatID = await insertCat(db);
    int secondCatID = await insertCat(db);

    int firstID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: firstCatID));
    int secondID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: secondCatID));

    expect(secondID, greaterThan(firstID));
  });
}

void testFeedID(AppDatabase Function() getDB) {
  test('set feedID', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);
    int catID = await insertCat(db);

    int feedAcptID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: catID));
    FeedAcceptance acceptance = await getFeedAcceptance(db, feedAcptID);

    expect(acceptance.feedID, equals(feedID));
  });

  test('foreignKey feedID', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO feedAcceptances (feedID, catID) VALUES (?, ?)', [999, catID]);
      },
      throwsA(
        isA<SqliteException>().having((e) => e.message, 'message', contains('FOREIGN KEY'))
      )
    );
  });

  test('cascade delete feedID', () async {
    AppDatabase db = getDB();

    int deletedFeedID = await insertFeed(db);
    int keptFeedID = await insertFeed(db);
    int catID = await insertCat(db);

    await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: deletedFeedID, catID: catID));
    int keptID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: keptFeedID, catID: catID));

    await (db.delete(db.feeds)..where((row) => row.feedID.equals(deletedFeedID))).go();

    List<FeedAcceptance> records = await db.select(db.feedAcceptances).get();

    expect(records.map((row) => row.feedAcptID).toList(), equals([keptID]));
  });
}

void testCatID(AppDatabase Function() getDB) {
  test('set catID', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);
    int catID = await insertCat(db);

    int feedAcptID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: catID));
    FeedAcceptance acceptance = await getFeedAcceptance(db, feedAcptID);

    expect(acceptance.catID, equals(catID));
  });

  test('foreignKey catID', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO feedAcceptances (feedID, catID) VALUES (?, ?)', [feedID, 999]);
      },
      throwsA(
        isA<SqliteException>().having((e) => e.message, 'message', contains('FOREIGN KEY'))
      )
    );
  });

  test('cascade delete catID', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);
    int deletedCatID = await insertCat(db);
    int keptCatID = await insertCat(db);

    await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: deletedCatID));
    int keptID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: keptCatID));

    await (db.delete(db.cats)..where((row) => row.catID.equals(deletedCatID))).go();

    List<FeedAcceptance> records = await db.select(db.feedAcceptances).get();

    expect(records.map((row) => row.feedAcptID).toList(), equals([keptID]));
  });
}

void testAcceptanceOptText(AppDatabase Function() getDB) {
  test('set acceptanceOptText', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);
    int catID = await insertCat(db);

    const acceptanceOptText = '很愛吃';

    int feedAcptID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: catID, acceptanceOptText: Value(acceptanceOptText)));
    FeedAcceptance acceptance = await getFeedAcceptance(db, feedAcptID);

    expect(acceptance.acceptanceOptText, equals(acceptanceOptText));
  });

  test('acceptanceOptText null', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);
    int catID = await insertCat(db);

    int feedAcptID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: catID, acceptanceOptText: Value(null)));
    FeedAcceptance acceptance = await getFeedAcceptance(db, feedAcptID);

    expect(acceptance.acceptanceOptText, isNull);
  });
}

void testNote(AppDatabase Function() getDB) {
  test('set note', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);
    int catID = await insertCat(db);

    const note = '備註';

    int feedAcptID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: catID, note: Value(note)));
    FeedAcceptance acceptance = await getFeedAcceptance(db, feedAcptID);

    expect(acceptance.note, equals(note));
  });

  test('note null', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);
    int catID = await insertCat(db);

    int feedAcptID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: catID, note: Value(null)));
    FeedAcceptance acceptance = await getFeedAcceptance(db, feedAcptID);

    expect(acceptance.note, isNull);
  });
}

void testUniqueFeedCat(AppDatabase Function() getDB) {
  test('unique feedID + catID', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);
    int catID = await insertCat(db);

    await db.customStatement('INSERT INTO feedAcceptances (feedID, catID) VALUES (?, ?)', [feedID, catID]);

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO feedAcceptances (feedID, catID) VALUES (?, ?)', [feedID, catID]);
      },
      throwsA(
        isA<SqliteException>().having((e) => e.message, 'message', contains('UNIQUE'))
      )
    );
  });

  test('same feedID with different catID', () async {
    AppDatabase db = getDB();

    int feedID = await insertFeed(db);
    int firstCatID = await insertCat(db);
    int secondCatID = await insertCat(db);

    int firstID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: firstCatID));
    int secondID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: secondCatID));

    expect((await getFeedAcceptance(db, firstID)).catID, equals(firstCatID));
    expect((await getFeedAcceptance(db, secondID)).catID, equals(secondCatID));
  });

  test('same catID with different feedID', () async {
    AppDatabase db = getDB();

    int firstFeedID = await insertFeed(db);
    int secondFeedID = await insertFeed(db);
    int catID = await insertCat(db);

    int firstID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: firstFeedID, catID: catID));
    int secondID = await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: secondFeedID, catID: catID));

    expect((await getFeedAcceptance(db, firstID)).feedID, equals(firstFeedID));
    expect((await getFeedAcceptance(db, secondID)).feedID, equals(secondFeedID));
  });
}
