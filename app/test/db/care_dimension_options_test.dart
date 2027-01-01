import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/constants/care_category.dart';
import 'package:meowlog/models/care_dimension_option.dart';

void main() {
  group('db/care_dimension_options', () {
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
    testColumnsRoundTrip(getDB);
    testForeignKey(getDB);
    testCascadeDelete(getDB);
  });
}

void testAutoIncrementKey(AppDatabase Function() getDB) {
  test('check auto increment', () async {
    AppDatabase db = getDB();

    int careDimID = await db.into(db.careDimensions).insert(CareDimensionsCompanion.insert(
      category: CareCategory.feed,
      code: 'testCode',
      label: 'testLabel',
    ));

    int firstID = await db.into(db.careDimensionOptions).insert(CareDimensionOptionsCompanion.insert(
      careDimID: careDimID,
      optText: 'testA',
      sortOrder: 1,
    ));
    int secondID = await db.into(db.careDimensionOptions).insert(CareDimensionOptionsCompanion.insert(
      careDimID: careDimID,
      optText: 'testB',
      sortOrder: 2,
    ));

    expect(secondID, greaterThan(firstID));
  });
}

void testColumnsRoundTrip(AppDatabase Function() getDB) {
  test('columns round trip', () async {
    AppDatabase db = getDB();

    int careDimID = await db.into(db.careDimensions).insert(CareDimensionsCompanion.insert(
      category: CareCategory.feed,
      code: 'testCode',
      label: 'testLabel',
    ));

    const optText = 'testOpt';
    const sortOrder = 3;

    int careDimOptID = await db.into(db.careDimensionOptions).insert(CareDimensionOptionsCompanion.insert(
      careDimID: careDimID,
      optText: optText,
      sortOrder: sortOrder,
    ));

    CareDimensionOption option = await (db.select(db.careDimensionOptions)..where((row) => row.careDimOptID.equals(careDimOptID))).getSingle();

    expect(option.careDimID, equals(careDimID));
    expect(option.optText, equals(optText));
    expect(option.sortOrder, equals(sortOrder));
  });
}

void testForeignKey(AppDatabase Function() getDB) {
  test('foreignKey careDimID', () async {
    AppDatabase db = getDB();

    await expectLater(
      () {
        return db.into(db.careDimensionOptions).insert(CareDimensionOptionsCompanion.insert(
              careDimID: 999,
              optText: 'testOpt',
              sortOrder: 3,
            ));
      },
      throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('FOREIGN KEY')))
    );
  });
}

void testCascadeDelete(AppDatabase Function() getDB) {
  test('cascade delete careDimID', () async {
    AppDatabase db = getDB();

    List<int> seedOptIDs = (await db.select(db.careDimensionOptions).get()).map((row) => row.careDimOptID).toList();

    int careDimID = await db.into(db.careDimensions).insert(CareDimensionsCompanion.insert(
      category: CareCategory.feed,
      code: 'testCode',
      label: 'testLabel',
    ));

    await db.into(db.careDimensionOptions).insert(CareDimensionOptionsCompanion.insert(
      careDimID: careDimID,
      optText: 'testA',
      sortOrder: 0,
    ));
    await db.into(db.careDimensionOptions).insert(CareDimensionOptionsCompanion.insert(
      careDimID: careDimID,
      optText: 'testB',
      sortOrder: 1,
    ));

    await (db.delete(db.careDimensions)..where((row) => row.careDimID.equals(careDimID))).go();

    List<CareDimensionOption> options = await db.select(db.careDimensionOptions).get();

    expect(seedOptIDs, isNotEmpty);
    expect(options.map((row) => row.careDimOptID).toList(), unorderedEquals(seedOptIDs));
  });
}
