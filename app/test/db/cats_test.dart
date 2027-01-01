import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/cat.dart';

void main() {
  group('db/cats', () {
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
    testDefaultValue(getDB);
    testBirthDate(getDB);
  });
}

void testAutoIncrementKey(AppDatabase Function() getDB) {
  test('check auto increment', () async {
    AppDatabase db = getDB();

    int firstID = await db.into(db.cats).insert(CatsCompanion(name: Value('testA')));
    int secondID = await db.into(db.cats).insert(CatsCompanion(name: Value('testB')));

    expect(secondID, greaterThan(firstID));
  });
}

void testDefaultValue(AppDatabase Function() getDB) {
  test('default isArchived = false', () async {
    AppDatabase db = getDB();

    int catID = await db.into(db.cats).insert(CatsCompanion.insert(name: 'testA'));

    Cat cat = await (db.select(db.cats)..where((row) => row.catID.equals(catID))).getSingle();

    expect(cat.isArchived, isFalse);
  });

  test('default birthDay = null', () async {
    AppDatabase db = getDB();

    int catID = await db.into(db.cats).insert(CatsCompanion.insert(name: 'testA'));

    Cat cat = await (db.select(db.cats)..where((row) => row.catID.equals(catID))).getSingle();

    expect(cat.birthDate, isNull);
  });
}

void testBirthDate(AppDatabase Function() getDB) {
  test('set birthDate', () async {
    AppDatabase db = getDB();

    final DateTime birthDate = DateTime.parse('2026-01-01');

    int catID = await db.into(db.cats).insert(CatsCompanion.insert(name: 'testA', birthDate: Value(birthDate)));
    Cat cat = await (db.select(db.cats)..where((row) => row.catID.equals(catID))).getSingle();

    expect(cat.birthDate, equals(birthDate));
  });

  test('check birthDate format in db', () async {
    AppDatabase db = getDB();

    const target = '2026-01-01';

    final DateTime birthDate = DateTime.parse(target);

    int catID = await db.into(db.cats).insert(CatsCompanion.insert(name: 'testA', birthDate: Value(birthDate)));
    
    QueryRow row = await db.customSelect('SELECT catID, birthDate FROM cats WHERE catID = ?', variables: [Variable.withInt(catID)]).getSingle();

    expect(row.data['birthDate'], isA<String>());
    expect(row.data['birthDate'], equals(target));
  });

  test('test null', () async {
    AppDatabase db = getDB();

    int catID = await db.into(db.cats).insert(CatsCompanion.insert(name: 'testA', birthDate: Value.absent()));

    Cat cat = await (db.select(db.cats)..where((row) => row.catID.equals(catID))).getSingle();

    expect(cat.birthDate, isNull);
  });

  for (final value in ['abc', '2026-1-1', '2026-01-01 05:30']) {
    test('illegal date format: $value', () async {
      AppDatabase db = getDB();

      await expectLater(
        () async {
          return  db.customStatement('INSERT INTO cats (name, birthDate) VALUES (?,?)', ['testName', value]);
        },
        throwsA(
          isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
        )
      );
    });
  }
}