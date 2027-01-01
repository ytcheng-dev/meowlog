import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/medical_record.dart';

void main() {
  group('db/medical_records', () {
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
    testReason(getDB);
    testCostAmount(getDB);
    testNote(getDB);
  });
}

Future<int> insertCat(AppDatabase db) {
  return db.into(db.cats).insert(CatsCompanion.insert(name: 'testCat'));
}

Future<MedicalRecord> getMedicalRecord(AppDatabase db, int medRecID) {
  return (db.select(db.medicalRecords)..where((row) => row.medRecID.equals(medRecID))).getSingle();
}

void testAutoIncrementKey(AppDatabase Function() getDB) {
  test('check auto increment', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int firstID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), reason: '健檢'));
    int secondID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), reason: '健檢'));

    expect(secondID, greaterThan(firstID));
  });
}

void testCatID(AppDatabase Function() getDB) {
  test('set catID', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int medRecID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), reason: '健檢'));
    MedicalRecord record = await getMedicalRecord(db, medRecID);

    expect(record.catID, equals(catID));
  });

  test('foreignKey catID', () async {
    AppDatabase db = getDB();

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO medicalRecords (catID, eventDate, reason) VALUES (?, ?, ?)', [999, '2026-01-05', '健檢']);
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

    await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: deletedCatID, eventDate: DateTime.parse('2026-01-05'), reason: '健檢'));
    int keptID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: keptCatID, eventDate: DateTime.parse('2026-01-05'), reason: '健檢'));

    await (db.delete(db.cats)..where((row) => row.catID.equals(deletedCatID))).go();

    List<MedicalRecord> records = await db.select(db.medicalRecords).get();

    expect(records.map((row) => row.medRecID).toList(), equals([keptID]));
  });
}

void testEventDate(AppDatabase Function() getDB) {
  test('set eventDate', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    final DateTime eventDate = DateTime.parse('2026-01-05');

    int medRecID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: catID, eventDate: eventDate, reason: '健檢'));
    MedicalRecord record = await getMedicalRecord(db, medRecID);

    expect(record.eventDate, equals(eventDate));
  });

  test('check eventDate format in db', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const target = '2026-01-05';

    int medRecID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse(target), reason: '健檢'));

    QueryRow row = await db.customSelect('SELECT medRecID, eventDate FROM medicalRecords WHERE medRecID = ?', variables: [Variable.withInt(medRecID)]).getSingle();

    expect(row.data['eventDate'], isA<String>());
    expect(row.data['eventDate'], equals(target));
  });

  for (final value in ['abc', '2026-1-5', '2026-01-05 10:30']) {
    test('illegal eventDate format: $value', () async {
      AppDatabase db = getDB();

      int catID = await insertCat(db);

      await expectLater(
        () async {
          return db.customStatement('INSERT INTO medicalRecords (catID, eventDate, reason) VALUES (?, ?, ?)', [catID, value, '健檢']);
        },
        throwsA(
          isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
        )
      );
    });
  }
}

void testReason(AppDatabase Function() getDB) {
  test('set reason', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const reason = '腸胃炎';

    int medRecID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), reason: reason));
    MedicalRecord record = await getMedicalRecord(db, medRecID);

    expect(record.reason, equals(reason));
  });
}

void testCostAmount(AppDatabase Function() getDB) {
  test('set costAmount', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const costAmount = 1500;

    int medRecID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), reason: '健檢', costAmount: Value(costAmount)));
    MedicalRecord record = await getMedicalRecord(db, medRecID);

    expect(record.costAmount, equals(costAmount));
  });

  test('costAmount null', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int medRecID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), reason: '健檢', costAmount: Value(null)));
    MedicalRecord record = await getMedicalRecord(db, medRecID);

    expect(record.costAmount, isNull);
  });
}

void testNote(AppDatabase Function() getDB) {
  test('set note', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const note = '備註';

    int medRecID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), reason: '健檢', note: Value(note)));
    MedicalRecord record = await getMedicalRecord(db, medRecID);

    expect(record.note, equals(note));
  });

  test('note null', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int medRecID = await db.into(db.medicalRecords).insert(MedicalRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), reason: '健檢', note: Value(null)));
    MedicalRecord record = await getMedicalRecord(db, medRecID);

    expect(record.note, isNull);
  });
}
