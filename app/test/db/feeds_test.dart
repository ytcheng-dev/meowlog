import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/feed.dart';

void main() {
  group('db/feeds', () {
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
    testFoodName(getDB);
    testStartDate(getDB);
    testEndDate(getDB);
    testFeedGranuleOptText(getDB);
    testNote(getDB);
  });
}

Future<Feed> getFeed(AppDatabase db, int feedID) {
  return (db.select(db.feeds)..where((row) => row.feedID.equals(feedID))).getSingle();
}

void testAutoIncrementKey(AppDatabase Function() getDB) {
  test('check auto increment', () async {
    AppDatabase db = getDB();

    int firstID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA'));
    int secondID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodB'));

    expect(secondID, greaterThan(firstID));
  });
}

void testFoodName(AppDatabase Function() getDB) {
  test('set foodName', () async {
    AppDatabase db = getDB();

    const foodName = 'foodA';

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: foodName));
    Feed feed = await getFeed(db, feedID);

    expect(feed.foodName, equals(foodName));
  });
}

void testStartDate(AppDatabase Function() getDB) {
  test('set startDate', () async {
    AppDatabase db = getDB();

    final DateTime startDate = DateTime.parse('2026-01-05');

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA', startDate: Value(startDate)));
    Feed feed = await getFeed(db, feedID);

    expect(feed.startDate, equals(startDate));
  });

  test('check startDate format in db', () async {
    AppDatabase db = getDB();

    const target = '2026-01-05';

    final DateTime startDate = DateTime.parse(target);

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA', startDate: Value(startDate)));

    QueryRow row = await db.customSelect('SELECT feedID, startDate FROM feeds WHERE feedID = ?', variables: [Variable.withInt(feedID)]).getSingle();

    expect(row.data['startDate'], isA<String>());
    expect(row.data['startDate'], equals(target));
  });

  test('startDate null', () async {
    AppDatabase db = getDB();

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA', startDate: Value(null)));
    Feed feed = await getFeed(db, feedID);

    expect(feed.startDate, isNull);
  });

  for (final value in ['abc', '2026-1-5', '2026-01-05 10:30']) {
    test('illegal startDate format: $value', () async {
      AppDatabase db = getDB();

      await expectLater(
        () async {
          return db.customStatement('INSERT INTO feeds (foodName, startDate) VALUES (?, ?)', ['foodA', value]);
        },
        throwsA(
          isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
        )
      );
    });
  }
}

void testEndDate(AppDatabase Function() getDB) {
  test('set endDate', () async {
    AppDatabase db = getDB();

    final DateTime endDate = DateTime.parse('2026-01-05');

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA', endDate: Value(endDate)));
    Feed feed = await getFeed(db, feedID);

    expect(feed.endDate, equals(endDate));
  });

  test('check endDate format in db', () async {
    AppDatabase db = getDB();

    const target = '2026-01-05';

    final DateTime endDate = DateTime.parse(target);

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA', endDate: Value(endDate)));

    QueryRow row = await db.customSelect('SELECT feedID, endDate FROM feeds WHERE feedID = ?', variables: [Variable.withInt(feedID)]).getSingle();

    expect(row.data['endDate'], isA<String>());
    expect(row.data['endDate'], equals(target));
  });

  test('endDate null', () async {
    AppDatabase db = getDB();

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA', endDate: Value(null)));
    Feed feed = await getFeed(db, feedID);

    expect(feed.endDate, isNull);
  });

  for (final value in ['abc', '2026-1-5', '2026-01-05 10:30']) {
    test('illegal endDate format: $value', () async {
      AppDatabase db = getDB();

      await expectLater(
        () async {
          return db.customStatement('INSERT INTO feeds (foodName, endDate) VALUES (?, ?)', ['foodA', value]);
        },
        throwsA(
          isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
        )
      );
    });
  }
}

void testFeedGranuleOptText(AppDatabase Function() getDB) {
  test('set feedGranuleOptText', () async {
    AppDatabase db = getDB();

    const feedGranuleOptText = '小顆粒';

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA', feedGranuleOptText: Value(feedGranuleOptText)));
    Feed feed = await getFeed(db, feedID);

    expect(feed.feedGranuleOptText, equals(feedGranuleOptText));
  });

  test('feedGranuleOptText null', () async {
    AppDatabase db = getDB();

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA', feedGranuleOptText: Value(null)));
    Feed feed = await getFeed(db, feedID);

    expect(feed.feedGranuleOptText, isNull);
  });
}

void testNote(AppDatabase Function() getDB) {
  test('set note', () async {
    AppDatabase db = getDB();

    const note = '備註';

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA', note: Value(note)));
    Feed feed = await getFeed(db, feedID);

    expect(feed.note, equals(note));
  });

  test('note null', () async {
    AppDatabase db = getDB();

    int feedID = await db.into(db.feeds).insert(FeedsCompanion.insert(foodName: 'foodA', note: Value(null)));
    Feed feed = await getFeed(db, feedID);

    expect(feed.note, isNull);
  });
}
