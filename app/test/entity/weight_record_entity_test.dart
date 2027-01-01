import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/cat_helper.dart';
import '../helper/weight_record_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/weight_record_entity.dart';

import 'package:meowlog/models/weight_record.dart';

void main() {
  group('entity/weight_record_entity', () {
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

    testQuery(getDB);
    testWatchQuery(getDB);
    testList(getDB);
    testWatchList(getDB);
    testCreate(getDB);
    testUpdate(getDB);
    testDelete(getDB);
  });
}

// 把預設資料的 index 換成實際的 wgtRecID，用來比對資料改變後與預設資料不一致的列表
List<int> idsOf(WeightRecordDefaultIDs data, List<int> indexes) {
  return indexes.map((i) => data.ids[i]).toList();
}

List<int> resultIDs(List<WeightRecord> results) {
  return results.map((r) => r.wgtRecID).toList();
}

void testQuery(AppDatabase Function() getDB) {
  group('query', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecord? record = await entity.query(99999);

      expect(record, isNull);
    });

    test('一般查詢', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteA');

      final WeightRecord? record = await entity.query(wgtRecID);

      WeightRecordHelper.expectAWeightRecord(record, wgtRecID: wgtRecID, catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteA');
    });
  });
}

void testWatchQuery(AppDatabase Function() getDB) {
  group('watchQuery', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      await expectLater(entity.watchQuery(999999), emits(isNull));
    });

    test('一般監聽', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteA');

      await expectLater(
        entity.watchQuery(wgtRecID),
        emits(isA<WeightRecord>().having((r) => r.weightInGrams, 'weightInGrams', 4200))
      );
    });

    test('監聽變更資料', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), weightInGrams: 4200, note: 'noteA');

      final queue = StreamQueue(entity.watchQuery(wgtRecID));
      addTearDown(queue.cancel);
      WeightRecordHelper.expectAWeightRecord(await queue.next, weightInGrams: 4200);
      await WeightRecordHelper.updateWeightRecord(db, wgtRecID, weightInGrams: 4300);
      WeightRecordHelper.expectAWeightRecord(await queue.next, weightInGrams: 4300);
    });

    test('監聽刪除資料', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), weightInGrams: 4200, note: 'noteA');

      final queue = StreamQueue(entity.watchQuery(wgtRecID));
      addTearDown(queue.cancel);
      WeightRecordHelper.expectAWeightRecord(await queue.next, weightInGrams: 4200);
      await WeightRecordHelper.deleteWeightRecord(db, wgtRecID);
      expect(await queue.next, isNull);
    });
  });
}

void testList(AppDatabase Function() getDB) {
  group('list', () {
    test('無輸入參數', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.list();

      // eventDate 由新到舊，同一天 wgtRecID 由大到小
      WeightRecordHelper.expectWeightRecords(results, data, [5, 2, 1, 6, 4, 7, 3, 0]);
    });

    test('catID = 第 0 隻貓', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.list(catID: data.catIDs[0]);

      WeightRecordHelper.expectWeightRecords(results, data, [5, 1, 7, 3]);
    });

    test('catID = 第 1 隻貓', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.list(catID: data.catIDs[1]);

      WeightRecordHelper.expectWeightRecords(results, data, [2, 6, 0]);
    });

    test('catID 沒有紀錄的貓', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.list(catID: data.catIDs[3]);

      expect(results, isEmpty);
    });

    test('eventDateFrom', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.list(eventDateFrom: DateTime.parse('2026-03-11'));

      // 包含 2026-03-11 當天
      WeightRecordHelper.expectWeightRecords(results, data, [5, 2, 1, 6, 4]);
    });

    test('eventDateTo', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.list(eventDateTo: DateTime.parse('2026-03-11'));

      // 包含 2026-03-11 當天
      WeightRecordHelper.expectWeightRecords(results, data, [6, 4, 7, 3, 0]);
    });

    test('eventDateFrom 與 eventDateTo 同一天', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.list(eventDateFrom: DateTime.parse('2026-03-11'), eventDateTo: DateTime.parse('2026-03-11'));

      WeightRecordHelper.expectWeightRecords(results, data, [6, 4]);
    });

    test('多個條件同時使用', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.list(catID: data.catIDs[0], eventDateTo: DateTime.parse('2026-03-11'));

      WeightRecordHelper.expectWeightRecords(results, data, [7, 3]);
    });

    test('pageSize 有值, pageNo = null', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.list(pageSize: 3);

      WeightRecordHelper.expectWeightRecords(results, data, [5, 2, 1]);
    });

    test('pageSize, pageNo 都有值', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.list(pageSize: 3, pageNo: 2);

      WeightRecordHelper.expectWeightRecords(results, data, [6, 4, 7]);
    });
  });
}

void testWatchList(AppDatabase Function() getDB) {
  group('watchList', () {
    test('沒有參數', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.watchList().first;

      WeightRecordHelper.expectWeightRecords(results, data, [5, 2, 1, 6, 4, 7, 3, 0]);
    });

    test('catID', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.watchList(catID: data.catIDs[0]).first;

      WeightRecordHelper.expectWeightRecords(results, data, [5, 1, 7, 3]);
    });

    test('eventDateFrom', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.watchList(eventDateFrom: DateTime.parse('2026-03-11')).first;

      WeightRecordHelper.expectWeightRecords(results, data, [5, 2, 1, 6, 4]);
    });

    test('eventDateTo', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final List<WeightRecord> results = await entity.watchList(eventDateTo: DateTime.parse('2026-03-11')).first;

      WeightRecordHelper.expectWeightRecords(results, data, [6, 4, 7, 3, 0]);
    });

    test('監聽中新增紀錄', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);
      final List<int> beforeIDs = idsOf(data, [5, 2, 1, 6, 4, 7, 3, 0]);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      expect(resultIDs(await queue.next), equals(beforeIDs));

      // 新增一筆日期最新的紀錄，排在最前面
      final int newID = await WeightRecordHelper.insertWeightRecord(db, catID: data.catIDs[0], eventDate: DateTime.parse('2026-03-13'), weightInGrams: 3900);

      expect(resultIDs(await queue.next), equals([newID, ...beforeIDs]));
    });

    test('監聽中刪除紀錄', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      expect(resultIDs(await queue.next), equals(idsOf(data, [5, 2, 1, 6, 4, 7, 3, 0])));

      await WeightRecordHelper.deleteWeightRecord(db, data.ids[2]);

      expect(resultIDs(await queue.next), equals(idsOf(data, [5, 1, 6, 4, 7, 3, 0])));
    });

    test('監聽 catID，紀錄改成別隻貓後離開條件範圍', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(catID: data.catIDs[0]));
      addTearDown(queue.cancel);

      WeightRecordHelper.expectWeightRecords(await queue.next, data, [5, 1, 7, 3]);

      // 把第 1 筆改成第 1 隻貓的紀錄
      await WeightRecordHelper.updateWeightRecord(db, data.ids[1], catID: data.catIDs[1]);

      expect(resultIDs(await queue.next), equals(idsOf(data, [5, 7, 3])));
    });

    test('監聽 eventDateFrom，紀錄改日期後進入條件範圍', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(eventDateFrom: DateTime.parse('2026-03-11')));
      addTearDown(queue.cancel);

      WeightRecordHelper.expectWeightRecords(await queue.next, data, [5, 2, 1, 6, 4]);

      // 把第 0 筆（2026-03-10）改成 2026-03-11
      await WeightRecordHelper.updateWeightRecord(db, data.ids[0], eventDate: DateTime.parse('2026-03-11'));

      expect(resultIDs(await queue.next), equals(idsOf(data, [5, 2, 1, 6, 4, 0])));
    });

    test('監聽 eventDateTo，紀錄改日期後離開條件範圍', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final WeightRecordDefaultIDs data = await WeightRecordHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(eventDateTo: DateTime.parse('2026-03-11')));
      addTearDown(queue.cancel);

      WeightRecordHelper.expectWeightRecords(await queue.next, data, [6, 4, 7, 3, 0]);

      // 把第 4 筆（2026-03-11）改成 2026-03-12
      await WeightRecordHelper.updateWeightRecord(db, data.ids[4], eventDate: DateTime.parse('2026-03-12'));

      expect(resultIDs(await queue.next), equals(idsOf(data, [6, 7, 3, 0])));
    });
  });
}

void testCreate(AppDatabase Function() getDB) {
  group('create', () {
    test('給所有欄位', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');

      final int wgtRecID = await entity.create(catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteA');

      final WeightRecord? record = await WeightRecordHelper.queryWeightRecord(db, wgtRecID);

      WeightRecordHelper.expectAWeightRecord(record, wgtRecID: wgtRecID, catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteA');
    });

    test('without note', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');

      final int wgtRecID = await entity.create(catID: catID, eventDate: eventDate, weightInGrams: 4200);

      final WeightRecord? record = await WeightRecordHelper.queryWeightRecord(db, wgtRecID);

      WeightRecordHelper.expectAWeightRecord(record, wgtRecID: wgtRecID, catID: catID, eventDate: eventDate, weightInGrams: 4200, nullNote: true);
    });
  });
}

void testUpdate(AppDatabase Function() getDB) {
  group('update', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final int count = await entity.update(9999, note: 'AAAA');

      expect(count, equals(0));
    });

    test('無任何更新內容', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), weightInGrams: 4200, note: 'noteA');

      final int count = await entity.update(wgtRecID);

      expect(count, equals(0));
    });

    test('確認只更新一筆資料', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);
      final DateTime eventDate0 = DateTime.parse('2026-03-10');
      final DateTime eventDate1 = DateTime.parse('2026-03-11');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID0 = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: eventDate0, weightInGrams: 4200, note: 'noteA');
      final int wgtRecID1 = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: eventDate1, weightInGrams: 4300, note: 'noteB');

      final int count = await entity.update(wgtRecID0, note: 'updateA');

      expect(count, equals(1));

      final WeightRecord? record0 = await WeightRecordHelper.queryWeightRecord(db, wgtRecID0);
      final WeightRecord? record1 = await WeightRecordHelper.queryWeightRecord(db, wgtRecID1);

      WeightRecordHelper.expectAWeightRecord(record0, eventDate: eventDate0, weightInGrams: 4200, note: 'updateA');
      WeightRecordHelper.expectAWeightRecord(record1, eventDate: eventDate1, weightInGrams: 4300, note: 'noteB');
    });

    test('eventDate', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);
      final DateTime updEventDate = DateTime.parse('2026-04-01');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), weightInGrams: 4200, note: 'noteA');

      final int count = await entity.update(wgtRecID, eventDate: updEventDate);

      expect(count, equals(1));

      final WeightRecord? record = await WeightRecordHelper.queryWeightRecord(db, wgtRecID);

      WeightRecordHelper.expectAWeightRecord(record, wgtRecID: wgtRecID, catID: catID, eventDate: updEventDate, weightInGrams: 4200, note: 'noteA');
    });

    test('weightInGrams', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteA');

      final int count = await entity.update(wgtRecID, weightInGrams: 4350);

      expect(count, equals(1));

      final WeightRecord? record = await WeightRecordHelper.queryWeightRecord(db, wgtRecID);

      WeightRecordHelper.expectAWeightRecord(record, wgtRecID: wgtRecID, catID: catID, eventDate: eventDate, weightInGrams: 4350, note: 'noteA');
    });

    test('note', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteA');

      final int count = await entity.update(wgtRecID, note: 'noteB');

      expect(count, equals(1));

      final WeightRecord? record = await WeightRecordHelper.queryWeightRecord(db, wgtRecID);

      WeightRecordHelper.expectAWeightRecord(record, wgtRecID: wgtRecID, catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteB');
    });

    test('clearNote', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteA');

      final int count = await entity.update(wgtRecID, clearNote: true);

      expect(count, equals(1));

      final WeightRecord? record = await WeightRecordHelper.queryWeightRecord(db, wgtRecID);

      WeightRecordHelper.expectAWeightRecord(record, wgtRecID: wgtRecID, catID: catID, eventDate: eventDate, weightInGrams: 4200, nullNote: true);
    });

    test('note vs clearNote', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteA');

      final int count = await entity.update(wgtRecID, note: 'noteB', clearNote: true);

      expect(count, equals(1));

      final WeightRecord? record = await WeightRecordHelper.queryWeightRecord(db, wgtRecID);

      WeightRecordHelper.expectAWeightRecord(record, wgtRecID: wgtRecID, catID: catID, eventDate: eventDate, weightInGrams: 4200, note: 'noteB');
    });
  });
}

void testDelete(AppDatabase Function() getDB) {
  group('delete', () {
    test('刪除存在的資料', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), weightInGrams: 4200);

      final int count = await entity.delete(wgtRecID);
      expect(count, equals(1));

      final WeightRecord? record = await WeightRecordHelper.queryWeightRecord(db, wgtRecID);
      expect(record, isNull);
    });

    test('刪除不存在的資料', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final int count = await entity.delete(99999999);

      expect(count, equals(0));
    });

    test('確認只刪除一筆資料', () async {
      final AppDatabase db = getDB();
      final WeightRecordEntity entity = WeightRecordEntity(db);

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int wgtRecID0 = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), weightInGrams: 4200);
      final int wgtRecID1 = await WeightRecordHelper.insertWeightRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-11'), weightInGrams: 4300);

      final int count = await entity.delete(wgtRecID0);
      expect(count, equals(1));

      final WeightRecord? record0 = await WeightRecordHelper.queryWeightRecord(db, wgtRecID0);
      expect(record0, isNull);

      final WeightRecord? record1 = await WeightRecordHelper.queryWeightRecord(db, wgtRecID1);
      expect(record1, isNotNull);
    });
  });
}
