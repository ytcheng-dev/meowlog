import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/constants/care_category.dart';
import 'package:meowlog/models/care_dimension.dart';

void main() {
  group('db/care_dimensions', () {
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
    testCategoryEnum(getDB);
    testCategoryCheck(getDB);
    testUniqueCategoryCode(getDB);
  });
}

Future<CareDimension> getCareDimension(AppDatabase db, int careDimID) async {
  return (db.select(db.careDimensions)..where((row) => row.careDimID.equals(careDimID))).getSingle();
}

void testAutoIncrementKey(AppDatabase Function() getDB) {
  test('check auto increment', () async {
    AppDatabase db = getDB();

    int firstID = await db.into(db.careDimensions).insert(CareDimensionsCompanion.insert(
      category: CareCategory.feed,
      code: 'testA',
      label: 'testA',
    ));
    int secondID = await db.into(db.careDimensions).insert(CareDimensionsCompanion.insert(
      category: CareCategory.feed,
      code: 'testB',
      label: 'testB',
    ));

    expect(secondID, greaterThan(firstID));
  });
}

void testCategoryEnum(AppDatabase Function() getDB) {
  test('category enum round trip', () async {
    AppDatabase db = getDB();

    const category = CareCategory.excretion;

    int careDimID = await db.into(db.careDimensions).insert(CareDimensionsCompanion.insert(
      category: category,
      code: 'testCode',
      label: 'testLabel',
    ));

    CareDimension careDim = await (db.select(db.careDimensions)..where((row) => row.careDimID.equals(careDimID))).getSingle();

    expect(careDim.category, equals(category));
  });
}

void testCategoryCheck(AppDatabase Function() getDB) {
  test('category CHECK rejects unknown value', () async {
    AppDatabase db = getDB();

    await expectLater(
      () => db.customStatement(
        "INSERT INTO careDimensions (category, code, label) VALUES ('food', 'testCode', 'testLabel')",
      ),
      throwsA(isA<SqliteException>()),
    );
  });
}

void testUniqueCategoryCode(AppDatabase Function() getDB) {
  test('unique category + code', () async {
    AppDatabase db = getDB();

    const category = 'feed';
    const code = 'testUniqueCode';

    await db.customStatement('INSERT INTO careDimensions (category, code, label) VALUES (?, ?, ?)', [category, code, 'testLabel']);

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO careDimensions (category, code, label) VALUES (?, ?, ?)', [category, code, 'testLabel']);
      },
      throwsA(
        isA<SqliteException>().having((e) => e.message, 'message', contains('UNIQUE'))
      )
    );
  });

  test('same category with different code', () async {
    AppDatabase db = getDB();

    const category = CareCategory.feed;
    const firstCode = 'testUniqueCodeA';
    const secondCode = 'testUniqueCodeB';

    int firstID = await db.into(db.careDimensions).insert(CareDimensionsCompanion.insert(category: category, code: firstCode, label: 'testLabel'));
    int secondID = await db.into(db.careDimensions).insert(CareDimensionsCompanion.insert(category: category, code: secondCode, label: 'testLabel'));

    expect((await getCareDimension(db, firstID)).code, equals(firstCode));
    expect((await getCareDimension(db, secondID)).code, equals(secondCode));
  });

  test('same code with different category', () async {
    AppDatabase db = getDB();

    const firstCategory = CareCategory.feed;
    const secondCategory = CareCategory.excretion;
    const code = 'testUniqueCode';

    int firstID = await db.into(db.careDimensions).insert(CareDimensionsCompanion.insert(category: firstCategory, code: code, label: 'testLabel'));
    int secondID = await db.into(db.careDimensions).insert(CareDimensionsCompanion.insert(category: secondCategory, code: code, label: 'testLabel'));

    expect((await getCareDimension(db, firstID)).category, equals(firstCategory));
    expect((await getCareDimension(db, secondID)).category, equals(secondCategory));
  });
}
