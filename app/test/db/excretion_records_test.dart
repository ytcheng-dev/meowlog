import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/constants/excretion_type.dart';
import 'package:meowlog/models/excretion_record.dart';

void main() {
  group('db/excretion_records', () {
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
    testEventTime(getDB);
    testExcretionType(getDB);
    testStoolGranuleOptText(getDB);
    testStoolTexOptText(getDB);
    testUrineCondOptText(getDB);
    testNote(getDB);
  });
}

Future<int> insertCat(AppDatabase db) {
  return db.into(db.cats).insert(CatsCompanion.insert(name: 'testCat'));
}

Future<ExcretionRecord> getExcretionRecord(AppDatabase db, int excRecID) {
  return (db.select(db.excretionRecords)..where((row) => row.excRecID.equals(excRecID))).getSingle();
}

void testAutoIncrementKey(AppDatabase Function() getDB) {
  test('check auto increment', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int firstID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine));
    int secondID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine));

    expect(secondID, greaterThan(firstID));
  });
}

void testCatID(AppDatabase Function() getDB) {
  test('set catID', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine));
    ExcretionRecord record = await getExcretionRecord(db, excRecID);

    expect(record.catID, equals(catID));
  });

  test('foreignKey catID', () async {
    AppDatabase db = getDB();

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO excretionRecords (catID, eventDate, excretionType) VALUES (?, ?, ?)', [999, '2026-01-05', 'urine']);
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

    await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: deletedCatID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine));
    int keptID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: keptCatID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine));

    await (db.delete(db.cats)..where((row) => row.catID.equals(deletedCatID))).go();

    List<ExcretionRecord> records = await db.select(db.excretionRecords).get();

    expect(records.map((row) => row.excRecID).toList(), equals([keptID]));
  });
}

void testEventDate(AppDatabase Function() getDB) {
  test('set eventDate', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    final DateTime eventDate = DateTime.parse('2026-01-05');

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: eventDate, excretionType: ExcretionType.urine));
    ExcretionRecord record = await getExcretionRecord(db, excRecID);

    expect(record.eventDate, equals(eventDate));
  });

  test('check eventDate format in db', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const target = '2026-01-05';

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse(target), excretionType: ExcretionType.urine));

    QueryRow row = await db.customSelect('SELECT excRecID, eventDate FROM excretionRecords WHERE excRecID = ?', variables: [Variable.withInt(excRecID)]).getSingle();

    expect(row.data['eventDate'], isA<String>());
    expect(row.data['eventDate'], equals(target));
  });

  for (final value in ['abc', '2026-1-5', '2026-01-05 10:30']) {
    test('illegal eventDate format: $value', () async {
      AppDatabase db = getDB();

      int catID = await insertCat(db);

      await expectLater(
        () async {
          return db.customStatement('INSERT INTO excretionRecords (catID, eventDate, excretionType) VALUES (?, ?, ?)', [catID, value, 'urine']);
        },
        throwsA(
          isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
        )
      );
    });
  }
}

void testEventTime(AppDatabase Function() getDB) {
  test('set eventTime', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const Duration eventTime = Duration(hours: 8, minutes: 5);

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine, eventTime: Value(eventTime)));
    ExcretionRecord record = await getExcretionRecord(db, excRecID);

    expect(record.eventTime, equals(eventTime));
  });

  test('check eventTime format in db', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const target = '08:05';

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine, eventTime: Value(Duration(hours: 8, minutes: 5))));

    QueryRow row = await db.customSelect('SELECT excRecID, eventTime FROM excretionRecords WHERE excRecID = ?', variables: [Variable.withInt(excRecID)]).getSingle();

    expect(row.data['eventTime'], isA<String>());
    expect(row.data['eventTime'], equals(target));
  });

  test('eventTime null', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine, eventTime: Value(null)));
    ExcretionRecord record = await getExcretionRecord(db, excRecID);

    expect(record.eventTime, isNull);
  });

  for (final value in ['abc', '8:05', '08:05:00', '25:00']) {
    test('illegal eventTime format: $value', () async {
      AppDatabase db = getDB();

      int catID = await insertCat(db);

      await expectLater(
        () async {
          return db.customStatement('INSERT INTO excretionRecords (catID, eventDate, excretionType, eventTime) VALUES (?, ?, ?, ?)', [catID, '2026-01-05', 'urine', value]);
        },
        throwsA(
          isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
        )
      );
    });
  }
}

void testExcretionType(AppDatabase Function() getDB) {
  for (final value in ExcretionType.values) {
    test('excretionType round trip: ${value.name}', () async {
      AppDatabase db = getDB();

      int catID = await insertCat(db);

      int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: value));
      ExcretionRecord record = await getExcretionRecord(db, excRecID);

      expect(record.excretionType, equals(value));
    });
  }

  test('excretionType CHECK rejects unknown value', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO excretionRecords (catID, eventDate, excretionType) VALUES (?, ?, ?)', [catID, '2026-01-05', 'vomit']);
      },
      throwsA(
        isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
      )
    );
  });
}

void testOptTextCheck(AppDatabase Function() getDB, String column, ExcretionType matchType, ExcretionType mismatchType) {
  test('$column allowed when excretionType = ${matchType.name}', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    await db.customStatement('INSERT INTO excretionRecords (catID, eventDate, excretionType, $column) VALUES (?, ?, ?, ?)', [catID, '2026-01-05', matchType.name, '選項']);

    QueryRow row = await db.customSelect('SELECT COUNT(*) AS c FROM excretionRecords').getSingle();

    expect(row.data['c'], equals(1));
  });

  test('$column rejected when excretionType = ${mismatchType.name}', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO excretionRecords (catID, eventDate, excretionType, $column) VALUES (?, ?, ?, ?)', [catID, '2026-01-05', mismatchType.name, '選項']);
      },
      throwsA(
        isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
      )
    );
  });

  for (final type in ExcretionType.values) {
    test('$column null when excretionType = ${type.name}', () async {
      AppDatabase db = getDB();

      int catID = await insertCat(db);

      await db.customStatement('INSERT INTO excretionRecords (catID, eventDate, excretionType, $column) VALUES (?, ?, ?, ?)', [catID, '2026-01-05', type.name, null]);

      QueryRow row = await db.customSelect('SELECT COUNT(*) AS c FROM excretionRecords').getSingle();

      expect(row.data['c'], equals(1));
    });
  }
}

void testStoolGranuleOptText(AppDatabase Function() getDB) {
  test('set stoolGranuleOptText', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const stoolGranuleOptText = '正常';

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.stool, stoolGranuleOptText: Value(stoolGranuleOptText)));
    ExcretionRecord record = await getExcretionRecord(db, excRecID);

    expect(record.stoolGranuleOptText, equals(stoolGranuleOptText));
  });

  testOptTextCheck(getDB, 'stoolGranuleOptText', ExcretionType.stool, ExcretionType.urine);
}

void testStoolTexOptText(AppDatabase Function() getDB) {
  test('set stoolTexOptText', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const stoolTexOptText = '成形';

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.stool, stoolTexOptText: Value(stoolTexOptText)));
    ExcretionRecord record = await getExcretionRecord(db, excRecID);

    expect(record.stoolTexOptText, equals(stoolTexOptText));
  });

  testOptTextCheck(getDB, 'stoolTexOptText', ExcretionType.stool, ExcretionType.urine);
}

void testUrineCondOptText(AppDatabase Function() getDB) {
  test('set urineCondOptText', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const urineCondOptText = '血尿';

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine, urineCondOptText: Value(urineCondOptText)));
    ExcretionRecord record = await getExcretionRecord(db, excRecID);

    expect(record.urineCondOptText, equals(urineCondOptText));
  });

  testOptTextCheck(getDB, 'urineCondOptText', ExcretionType.urine, ExcretionType.stool);
}

void testNote(AppDatabase Function() getDB) {
  test('set note', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    const note = '備註';

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine, note: Value(note)));
    ExcretionRecord record = await getExcretionRecord(db, excRecID);

    expect(record.note, equals(note));
  });

  test('note null', () async {
    AppDatabase db = getDB();

    int catID = await insertCat(db);

    int excRecID = await db.into(db.excretionRecords).insert(ExcretionRecordsCompanion.insert(catID: catID, eventDate: DateTime.parse('2026-01-05'), excretionType: ExcretionType.urine, note: Value(null)));
    ExcretionRecord record = await getExcretionRecord(db, excRecID);

    expect(record.note, isNull);
  });
}
