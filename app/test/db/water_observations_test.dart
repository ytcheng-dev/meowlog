import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/water_observation.dart';

void main() {
  group('db/water_observations', () {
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
    testCatID(getDB);
    testEventDate(getDB);
    testWaterLevelOptText(getDB);
    testNote(getDB);
  });
}

Future<int> insertCat(AppDatabase db) {
  return db.into(db.cats).insert(CatsCompanion.insert(name: 'testCat'));
}

Future<WaterObservation> getWaterObservation(AppDatabase db, int waterObsID) {
  return (db.select(db.waterObservations)..where((row) => row.waterObsID.equals(waterObsID))).getSingle();
}

void testAutoIncrementKey(AppDatabase Function() getDB) {
  test('check auto increment', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int firstID = await db.into(db.waterObservations).insert(WaterObservationsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), waterLevelOptText: '正常'));
    int secondID = await db.into(db.waterObservations).insert(WaterObservationsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), waterLevelOptText: '正常'));

    expect(secondID, greaterThan(firstID));
  });
}

void testCatID(AppDatabase Function() getDB) {
  test('set catID', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int waterObsID = await db.into(db.waterObservations).insert(WaterObservationsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), waterLevelOptText: '正常'));
    WaterObservation record = await getWaterObservation(db, waterObsID);

    expect(record.catID, equals(catID));
  });

  test('foreignKey catID', () async {
    AppDatabase db = getDB();

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO waterObservations (catID, eventDate, waterLevelOptText) VALUES (?, ?, ?)', [999, '2026-01-05', '正常']);
      },
      throwsA(
        isA<SqliteException>().having((e) => e.message, 'message', contains('FOREIGN KEY'))
      )
    );
  });

  test('cascade delete catID', () async {
    AppDatabase db = getDB();

    int deletedCatID = await insertCat(db);
    int keptCatID = await insertCat(db);

    await db.into(db.waterObservations).insert(WaterObservationsCompanion.insert(catID: deletedCatID, eventDate: DateTime.parse('2026-01-05'), waterLevelOptText: '正常'));
    int keptID = await db.into(db.waterObservations).insert(WaterObservationsCompanion.insert(catID: keptCatID, eventDate: DateTime.parse('2026-01-05'), waterLevelOptText: '正常'));

    await (db.delete(db.cats)..where((row) => row.catID.equals(deletedCatID))).go();

    List<WaterObservation> records = await db.select(db.waterObservations).get();

    expect(records.map((row) => row.waterObsID).toList(), equals([keptID]));
  });
}

void testEventDate(AppDatabase Function() getDB) {
  test('set eventDate', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    final DateTime eventDate = DateTime.parse('2026-01-05');

    int waterObsID = await db.into(db.waterObservations).insert(WaterObservationsCompanion.insert(catID: catID, eventDate: eventDate, waterLevelOptText: '正常'));
    WaterObservation record = await getWaterObservation(db, waterObsID);

    expect(record.eventDate, equals(eventDate));
  });

  test('check eventDate format in db', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const target = '2026-01-05';

    int waterObsID = await db.into(db.waterObservations).insert(WaterObservationsCompanion.insert(catID: catID, eventDate: DateTime.parse(target), waterLevelOptText: '正常'));

    QueryRow row = await db.customSelect('SELECT waterObsID, eventDate FROM waterObservations WHERE waterObsID = ?', variables: [Variable.withInt(waterObsID)]).getSingle();

    expect(row.data['eventDate'], isA<String>());
    expect(row.data['eventDate'], equals(target));
  });

  for (final value in ['abc', '2026-1-5', '2026-01-05 10:30']) {
    test('illegal eventDate format: $value', () async {
      AppDatabase db = getDB();

      int catID = await insertCat(db);

      await expectLater(
        () async {
          return db.customStatement('INSERT INTO waterObservations (catID, eventDate, waterLevelOptText) VALUES (?, ?, ?)', [catID, value, '正常']);
        },
        throwsA(
          isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
        )
      );
    });
  }
}

void testWaterLevelOptText(AppDatabase Function() getDB) {
  test('set waterLevelOptText', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const waterLevelOptText = '變少';

    int waterObsID = await db.into(db.waterObservations).insert(WaterObservationsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), waterLevelOptText: waterLevelOptText));
    WaterObservation record = await getWaterObservation(db, waterObsID);

    expect(record.waterLevelOptText, equals(waterLevelOptText));
  });
}

void testNote(AppDatabase Function() getDB) {
  test('set note', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const note = '備註';

    int waterObsID = await db.into(db.waterObservations).insert(WaterObservationsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), waterLevelOptText: '正常', note: Value(note)));
    WaterObservation record = await getWaterObservation(db, waterObsID);

    expect(record.note, equals(note));
  });

  test('note null', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int waterObsID = await db.into(db.waterObservations).insert(WaterObservationsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), waterLevelOptText: '正常', note: Value(null)));
    WaterObservation record = await getWaterObservation(db, waterObsID);

    expect(record.note, isNull);
  });
}
