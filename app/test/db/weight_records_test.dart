import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/weight_record.dart';

void main() {
  group('db/weight_records', () {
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
    testWeightInGrams(getDB);
    testNote(getDB);
  });
}

Future<int> insertCat(AppDatabase db) {
  return db.into(db.cats).insert(CatsCompanion.insert(name: 'testCat'));
}

Future<WeightRecord> getWeightRecord(AppDatabase db, int wgtRecID) {
  return (db.select(db.weightRecords)..where((row) => row.wgtRecID.equals(wgtRecID))).getSingle();
}

void testAutoIncrementKey(AppDatabase Function() getDB) {
  test('check auto increment', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int firstID = await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), weightInGrams: 4000));
    int secondID = await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), weightInGrams: 4000));

    expect(secondID, greaterThan(firstID));
  });
}

void testCatID(AppDatabase Function() getDB) {
  test('set catID', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int wgtRecID = await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), weightInGrams: 4000));
    WeightRecord record = await getWeightRecord(db, wgtRecID);

    expect(record.catID, equals(catID));
  });

  test('foreignKey catID', () async {
    AppDatabase db = getDB();

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO weightRecords (catID, eventDate, weightInGrams) VALUES (?, ?, ?)', [999, '2026-01-05', 4000]);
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

    await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: deletedCatID, eventDate: DateTime.parse('2026-01-05'), weightInGrams: 4000));
    int keptID = await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: keptCatID, eventDate: DateTime.parse('2026-01-05'), weightInGrams: 4000));

    await (db.delete(db.cats)..where((row) => row.catID.equals(deletedCatID))).go();

    List<WeightRecord> records = await db.select(db.weightRecords).get();

    expect(records.map((row) => row.wgtRecID).toList(), equals([keptID]));
  });

  test('cascade delete catID notifies watchers', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int wgtRecID = await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), weightInGrams: 4000));

    final future = db.select(db.weightRecords).watch().take(2).toList();

    await (db.delete(db.cats)..where((row) => row.catID.equals(catID))).go();

    final List<List<WeightRecord>> emitted = await future;

    expect(emitted[0].map((row) => row.wgtRecID).toList(), equals([wgtRecID]));
    expect(emitted[1], isEmpty);
  });
}

void testEventDate(AppDatabase Function() getDB) {
  test('set eventDate', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    final DateTime eventDate = DateTime.parse('2026-01-05');

    int wgtRecID = await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: catID, eventDate: eventDate, weightInGrams: 4000));
    WeightRecord record = await getWeightRecord(db, wgtRecID);

    expect(record.eventDate, equals(eventDate));
  });

  test('check eventDate format in db', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const target = '2026-01-05';

    int wgtRecID = await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse(target), weightInGrams: 4000));

    QueryRow row = await db.customSelect('SELECT wgtRecID, eventDate FROM weightRecords WHERE wgtRecID = ?', variables: [Variable.withInt(wgtRecID)]).getSingle();

    expect(row.data['eventDate'], isA<String>());
    expect(row.data['eventDate'], equals(target));
  });

  for (final value in ['abc', '2026-1-5', '2026-01-05 10:30']) {
    test('illegal eventDate format: $value', () async {
      AppDatabase db = getDB();

      int catID = await insertCat(db);

      await expectLater(
        () async {
          return db.customStatement('INSERT INTO weightRecords (catID, eventDate, weightInGrams) VALUES (?, ?, ?)', [catID, value, 4000]);
        },
        throwsA(
          isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
        )
      );
    });
  }
}

void testWeightInGrams(AppDatabase Function() getDB) {
  test('set weightInGrams', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const weightInGrams = 4250;

    int wgtRecID = await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), weightInGrams: weightInGrams));
    WeightRecord record = await getWeightRecord(db, wgtRecID);

    expect(record.weightInGrams, equals(weightInGrams));
  });
}

void testNote(AppDatabase Function() getDB) {
  test('set note', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const note = '備註';

    int wgtRecID = await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), weightInGrams: 4000, note: Value(note)));
    WeightRecord record = await getWeightRecord(db, wgtRecID);

    expect(record.note, equals(note));
  });

  test('note null', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int wgtRecID = await db.into(db.weightRecords).insert(WeightRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), weightInGrams: 4000, note: Value(null)));
    WeightRecord record = await getWeightRecord(db, wgtRecID);

    expect(record.note, isNull);
  });
}
