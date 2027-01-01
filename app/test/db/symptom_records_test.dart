import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/constants/symptom_type.dart';
import 'package:meowlog/models/symptom_record.dart';

void main() {
  group('db/symptom_records', () {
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
    testSymptomType(getDB);
    testNote(getDB);
  });
}

Future<int> insertCat(AppDatabase db) {
  return db.into(db.cats).insert(CatsCompanion.insert(name: 'testCat'));
}

Future<SymptomRecord> getSymptomRecord(AppDatabase db, int symRecID) {
  return (db.select(db.symptomRecords)..where((row) => row.symRecID.equals(symRecID))).getSingle();
}

void testAutoIncrementKey(AppDatabase Function() getDB) {
  test('check auto increment', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int firstID = await db.into(db.symptomRecords).insert(SymptomRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), symptomType: SymptomType.vomiting));
    int secondID = await db.into(db.symptomRecords).insert(SymptomRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), symptomType: SymptomType.vomiting));

    expect(secondID, greaterThan(firstID));
  });
}

void testCatID(AppDatabase Function() getDB) {
  test('set catID', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int symRecID = await db.into(db.symptomRecords).insert(SymptomRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), symptomType: SymptomType.vomiting));
    SymptomRecord record = await getSymptomRecord(db, symRecID);

    expect(record.catID, equals(catID));
  });

  test('foreignKey catID', () async {
    AppDatabase db = getDB();

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO symptomRecords (catID, eventDate, symptomType) VALUES (?, ?, ?)', [999, '2026-01-05', 'vomiting']);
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

    await db.into(db.symptomRecords).insert(SymptomRecordsCompanion.insert(catID: deletedCatID, eventDate: DateTime.parse('2026-01-05'), symptomType: SymptomType.vomiting));
    int keptID = await db.into(db.symptomRecords).insert(SymptomRecordsCompanion.insert(catID: keptCatID, eventDate: DateTime.parse('2026-01-05'), symptomType: SymptomType.vomiting));

    await (db.delete(db.cats)..where((row) => row.catID.equals(deletedCatID))).go();

    List<SymptomRecord> records = await db.select(db.symptomRecords).get();

    expect(records.map((row) => row.symRecID).toList(), equals([keptID]));
  });
}

void testEventDate(AppDatabase Function() getDB) {
  test('set eventDate', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    final DateTime eventDate = DateTime.parse('2026-01-05');

    int symRecID = await db.into(db.symptomRecords).insert(SymptomRecordsCompanion.insert(catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting));
    SymptomRecord record = await getSymptomRecord(db, symRecID);

    expect(record.eventDate, equals(eventDate));
  });

  test('check eventDate format in db', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const target = '2026-01-05';

    int symRecID = await db.into(db.symptomRecords).insert(SymptomRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse(target), symptomType: SymptomType.vomiting));

    QueryRow row = await db.customSelect('SELECT symRecID, eventDate FROM symptomRecords WHERE symRecID = ?', variables: [Variable.withInt(symRecID)]).getSingle();

    expect(row.data['eventDate'], isA<String>());
    expect(row.data['eventDate'], equals(target));
  });

  for (final value in ['abc', '2026-1-5', '2026-01-05 10:30']) {
    test('illegal eventDate format: $value', () async {
      AppDatabase db = getDB();

      int catID = await insertCat(db);

      await expectLater(
        () async {
          return db.customStatement('INSERT INTO symptomRecords (catID, eventDate, symptomType) VALUES (?, ?, ?)', [catID, value, 'vomiting']);
        },
        throwsA(
          isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
        )
      );
    });
  }
}

void testSymptomType(AppDatabase Function() getDB) {
  for (final value in SymptomType.values) {
    test('symptomType round trip: ${value.name}', () async {
      AppDatabase db = getDB();

      int catID = await insertCat(db);

      int symRecID = await db.into(db.symptomRecords).insert(SymptomRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), symptomType: value));
      SymptomRecord record = await getSymptomRecord(db, symRecID);

      expect(record.symptomType, equals(value));
    });
  }

  test('symptomType CHECK rejects unknown value', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO symptomRecords (catID, eventDate, symptomType) VALUES (?, ?, ?)', [catID, '2026-01-05', 'allergy']);
      },
      throwsA(
        isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
      )
    );
  });
}

void testNote(AppDatabase Function() getDB) {
  test('set note', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const note = '備註';

    int symRecID = await db.into(db.symptomRecords).insert(SymptomRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), symptomType: SymptomType.vomiting, note: Value(note)));
    SymptomRecord record = await getSymptomRecord(db, symRecID);

    expect(record.note, equals(note));
  });

  test('note null', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int symRecID = await db.into(db.symptomRecords).insert(SymptomRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), symptomType: SymptomType.vomiting, note: Value(null)));
    SymptomRecord record = await getSymptomRecord(db, symRecID);

    expect(record.note, isNull);
  });
}
