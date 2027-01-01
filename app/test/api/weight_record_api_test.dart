import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/cat_helper.dart';
import '../helper/weight_record_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/cat_entity.dart';
import 'package:meowlog/entity/weight_record_entity.dart';

import 'package:meowlog/api/weight_record_api.dart';

void main() {
  group('api/weight_record_api', () {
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

    testCreate(getDB);
  });
}

// 固定的「今天」：不放在午夜
final DateTime fixedNow = DateTime(2026, 8, 15, 15, 30);

WeightRecordApi createWeightRecordApi(AppDatabase db) {
  return WeightRecordApi(WeightRecordEntity(db), CatEntity(db));
}

void testCreate(AppDatabase Function() getDB) {
  group('create', () {
    test('所有欄位', () async {
      final AppDatabase db = getDB();
      final WeightRecordApi api = createWeightRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');
      final DateTime eventDate = DateTime.parse('2026-08-10');

      int wgtRecID = await withClock(Clock.fixed(fixedNow), () => api.create(
        catID: catID, eventDate: eventDate, weightInGrams: 4200
      ));

      WeightRecordHelper.expectAWeightRecord(await WeightRecordHelper.queryWeightRecord(db, wgtRecID),
        catID: catID, eventDate: eventDate, weightInGrams: 4200, nullNote: true
      );
    });

    test('weightInGrams = 1', () async {
      final AppDatabase db = getDB();
      final WeightRecordApi api = createWeightRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');

      int wgtRecID = await withClock(Clock.fixed(fixedNow), () => api.create(
        catID: catID, eventDate: DateTime.parse('2026-08-10'), weightInGrams: 1
      ));

      WeightRecordHelper.expectAWeightRecord(await WeightRecordHelper.queryWeightRecord(db, wgtRecID), weightInGrams: 1);
    });

    test('weightInGrams = 30000', () async {
      final AppDatabase db = getDB();
      final WeightRecordApi api = createWeightRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');

      int wgtRecID = await withClock(Clock.fixed(fixedNow), () => api.create(
        catID: catID, eventDate: DateTime.parse('2026-08-10'), weightInGrams: 30000
      ));

      WeightRecordHelper.expectAWeightRecord(await WeightRecordHelper.queryWeightRecord(db, wgtRecID), weightInGrams: 30000);
    });

    test('weightInGrams = 0', () async {
      final AppDatabase db = getDB();
      final WeightRecordApi api = createWeightRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(
          catID: catID, eventDate: DateTime.parse('2026-08-10'), weightInGrams: 0
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', WeightRecordErrorCode.invalidWeightInGrams))
      );
    });

    test('weightInGrams = 30001', () async {
      final AppDatabase db = getDB();
      final WeightRecordApi api = createWeightRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(
          catID: catID, eventDate: DateTime.parse('2026-08-10'), weightInGrams: 30001
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', WeightRecordErrorCode.invalidWeightInGrams))
      );
    });

    test('eventDate 是今天（時間較晚）', () async {
      final AppDatabase db = getDB();
      final WeightRecordApi api = createWeightRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');

      int wgtRecID = await withClock(Clock.fixed(fixedNow), () => api.create(
        catID: catID, eventDate: DateTime.parse('2026-08-15 23:59'), weightInGrams: 4200
      ));

      WeightRecordHelper.expectAWeightRecord(await WeightRecordHelper.queryWeightRecord(db, wgtRecID),
        eventDate: DateTime.parse('2026-08-15')
      );
    });

    test('eventDate 是明天', () async {
      final AppDatabase db = getDB();
      final WeightRecordApi api = createWeightRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(
          catID: catID, eventDate: DateTime.parse('2026-08-16'), weightInGrams: 4200
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', WeightRecordErrorCode.invalidEventDate))
      );
    });

    test('catID <= 0', () async {
      final AppDatabase db = getDB();
      final WeightRecordApi api = createWeightRecordApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(
          catID: 0, eventDate: DateTime.parse('2026-08-10'), weightInGrams: 4200
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', WeightRecordErrorCode.invalidCatID))
      );
    });

    test('catID 不存在', () async {
      final AppDatabase db = getDB();
      final WeightRecordApi api = createWeightRecordApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(
          catID: 123444, eventDate: DateTime.parse('2026-08-10'), weightInGrams: 4200
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', WeightRecordErrorCode.invalidCatID))
      );
    });

    test('貓已封存', () async {
      final AppDatabase db = getDB();
      final WeightRecordApi api = createWeightRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test', isArchived: true);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(
          catID: catID, eventDate: DateTime.parse('2026-08-10'), weightInGrams: 4200
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', WeightRecordErrorCode.catAlreadyArchived))
      );
    });
  });
}
