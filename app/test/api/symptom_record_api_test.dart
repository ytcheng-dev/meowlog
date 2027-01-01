import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/cat_helper.dart';
import '../helper/symptom_record_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/cat_entity.dart';
import 'package:meowlog/entity/symptom_record_entity.dart';

import 'package:meowlog/api/symptom_record_api.dart';

import 'package:meowlog/constants/symptom_type.dart';

void main() {
  group('api/symptom_record_api', () {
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

SymptomRecordApi createSymptomRecordApi(AppDatabase db) {
  return SymptomRecordApi(SymptomRecordEntity(db), CatEntity(db));
}

void testCreate(AppDatabase Function() getDB) {
  group('create', () {
    test('所有欄位', () async {
      final AppDatabase db = getDB();
      final SymptomRecordApi api = createSymptomRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');
      final DateTime eventDate = DateTime.parse('2026-08-10');

      int symRecID = await withClock(Clock.fixed(fixedNow), () => api.create(
        catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'note'
      ));

      SymptomRecordHelper.expectASymptomRecord(await SymptomRecordHelper.querySymptomRecord(db, symRecID),
        catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'note'
      );
    });

    test('沒有 note', () async {
      final AppDatabase db = getDB();
      final SymptomRecordApi api = createSymptomRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');
      final DateTime eventDate = DateTime.parse('2026-08-10');

      int symRecID = await withClock(Clock.fixed(fixedNow), () => api.create(
        catID: catID, eventDate: eventDate, symptomType: SymptomType.other
      ));

      SymptomRecordHelper.expectASymptomRecord(await SymptomRecordHelper.querySymptomRecord(db, symRecID),
        catID: catID, eventDate: eventDate, symptomType: SymptomType.other, nullNote: true
      );
    });

    test('note 前後有空白', () async {
      final AppDatabase db = getDB();
      final SymptomRecordApi api = createSymptomRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');

      int symRecID = await withClock(Clock.fixed(fixedNow), () => api.create(
        catID: catID, eventDate: DateTime.parse('2026-08-10'), symptomType: SymptomType.vomiting, note: ' note '
      ));

      SymptomRecordHelper.expectASymptomRecord(await SymptomRecordHelper.querySymptomRecord(db, symRecID), note: 'note');
    });

    test('note 是空白字串', () async {
      final AppDatabase db = getDB();
      final SymptomRecordApi api = createSymptomRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');

      int symRecID = await withClock(Clock.fixed(fixedNow), () => api.create(
        catID: catID, eventDate: DateTime.parse('2026-08-10'), symptomType: SymptomType.vomiting, note: '  '
      ));

      SymptomRecordHelper.expectASymptomRecord(await SymptomRecordHelper.querySymptomRecord(db, symRecID), nullNote: true);
    });

    test('eventDate 是今天（時間較晚）', () async {
      final AppDatabase db = getDB();
      final SymptomRecordApi api = createSymptomRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');

      int symRecID = await withClock(Clock.fixed(fixedNow), () => api.create(
        catID: catID, eventDate: DateTime.parse('2026-08-15 23:59'), symptomType: SymptomType.vomiting
      ));

      SymptomRecordHelper.expectASymptomRecord(await SymptomRecordHelper.querySymptomRecord(db, symRecID),
        eventDate: DateTime.parse('2026-08-15')
      );
    });

    test('eventDate 是明天', () async {
      final AppDatabase db = getDB();
      final SymptomRecordApi api = createSymptomRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test');

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(
          catID: catID, eventDate: DateTime.parse('2026-08-16'), symptomType: SymptomType.vomiting
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SymptomRecordErrorCode.invalidEventDate))
      );
    });

    test('catID <= 0', () async {
      final AppDatabase db = getDB();
      final SymptomRecordApi api = createSymptomRecordApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(
          catID: 0, eventDate: DateTime.parse('2026-08-10'), symptomType: SymptomType.vomiting
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SymptomRecordErrorCode.invalidCatID))
      );
    });

    test('catID 不存在', () async {
      final AppDatabase db = getDB();
      final SymptomRecordApi api = createSymptomRecordApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(
          catID: 123444, eventDate: DateTime.parse('2026-08-10'), symptomType: SymptomType.vomiting
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SymptomRecordErrorCode.invalidCatID))
      );
    });

    test('貓已封存', () async {
      final AppDatabase db = getDB();
      final SymptomRecordApi api = createSymptomRecordApi(db);
      final int catID = await CatHelper.insertCat(db, name: 'test', isArchived: true);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(
          catID: catID, eventDate: DateTime.parse('2026-08-10'), symptomType: SymptomType.vomiting
        )),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SymptomRecordErrorCode.catAlreadyArchived))
      );
    });
  });
}
