import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/cat_helper.dart';
import '../helper/symptom_record_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/constants/symptom_type.dart';
import 'package:meowlog/entity/symptom_record_entity.dart';

import 'package:meowlog/models/symptom_record.dart';

void main() {
  group('entity/symptom_record_entity', () {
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

// 把預設資料的 index 換成實際的 symRecID，用來比對資料改變後與預設資料不一致的列表
List<int> idsOf(SymptomRecordDefaultIDs data, List<int> indexes) {
  return indexes.map((i) => data.ids[i]).toList();
}

List<int> resultIDs(List<SymptomRecord> results) {
  return results.map((r) => r.symRecID).toList();
}

void testQuery(AppDatabase Function() getDB) {
  group('query', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecord? record = await entity.query(99999);

      expect(record, isNull);
    });

    test('一般查詢', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'noteA');

      final SymptomRecord? record = await entity.query(symRecID);

      SymptomRecordHelper.expectASymptomRecord(record, symRecID: symRecID, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'noteA');
    });
  });
}

void testWatchQuery(AppDatabase Function() getDB) {
  group('watchQuery', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      await expectLater(entity.watchQuery(999999), emits(isNull));
    });

    test('一般監聽', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: eventDate, symptomType: SymptomType.other, note: 'noteA');

      await expectLater(
        entity.watchQuery(symRecID),
        emits(isA<SymptomRecord>().having((r) => r.note, 'note', 'noteA'))
      );
    });

    test('監聽變更資料', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), symptomType: SymptomType.other, note: 'noteA');

      final queue = StreamQueue(entity.watchQuery(symRecID));
      addTearDown(queue.cancel);
      SymptomRecordHelper.expectASymptomRecord(await queue.next, note: 'noteA');
      await SymptomRecordHelper.updateSymptomRecord(db, symRecID, note: 'noteB');
      SymptomRecordHelper.expectASymptomRecord(await queue.next, note: 'noteB');
    });

    test('監聽刪除資料', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), symptomType: SymptomType.other, note: 'noteA');

      final queue = StreamQueue(entity.watchQuery(symRecID));
      addTearDown(queue.cancel);
      SymptomRecordHelper.expectASymptomRecord(await queue.next, note: 'noteA');
      await SymptomRecordHelper.deleteSymptomRecord(db, symRecID);
      expect(await queue.next, isNull);
    });
  });
}

void testList(AppDatabase Function() getDB) {
  group('list', () {
    test('無輸入參數', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list();

      // eventDate 由新到舊，同一天 symRecID 由大到小
      SymptomRecordHelper.expectSymptomRecords(results, data, [5, 2, 1, 6, 4, 7, 3, 0]);
    });

    test('catID = 第 0 隻貓', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(catID: data.catIDs[0]);

      SymptomRecordHelper.expectSymptomRecords(results, data, [5, 1, 7, 3]);
    });

    test('catID = 第 1 隻貓', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(catID: data.catIDs[1]);

      SymptomRecordHelper.expectSymptomRecords(results, data, [2, 6, 0]);
    });

    test('catID 沒有紀錄的貓', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(catID: data.catIDs[3]);

      expect(results, isEmpty);
    });

    test('eventDateFrom', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(eventDateFrom: DateTime.parse('2026-03-11'));

      // 包含 2026-03-11 當天
      SymptomRecordHelper.expectSymptomRecords(results, data, [5, 2, 1, 6, 4]);
    });

    test('eventDateTo', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(eventDateTo: DateTime.parse('2026-03-11'));

      // 包含 2026-03-11 當天
      SymptomRecordHelper.expectSymptomRecords(results, data, [6, 4, 7, 3, 0]);
    });

    test('eventDateFrom 與 eventDateTo 同一天', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(eventDateFrom: DateTime.parse('2026-03-11'), eventDateTo: DateTime.parse('2026-03-11'));

      SymptomRecordHelper.expectSymptomRecords(results, data, [6, 4]);
    });

    test('symptomType = vomiting', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(symptomType: SymptomType.vomiting);

      SymptomRecordHelper.expectSymptomRecords(results, data, [5, 2, 3, 0]);
    });

    test('symptomType = other', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(symptomType: SymptomType.other);

      SymptomRecordHelper.expectSymptomRecords(results, data, [1, 6, 4, 7]);
    });

    test('多個條件同時使用', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(catID: data.catIDs[0], symptomType: SymptomType.vomiting);

      SymptomRecordHelper.expectSymptomRecords(results, data, [5, 3]);
    });

    test('pageSize 有值, pageNo = null', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(pageSize: 3);

      SymptomRecordHelper.expectSymptomRecords(results, data, [5, 2, 1]);
    });

    test('pageSize, pageNo 都有值', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.list(pageSize: 3, pageNo: 2);

      SymptomRecordHelper.expectSymptomRecords(results, data, [6, 4, 7]);
    });
  });
}

void testWatchList(AppDatabase Function() getDB) {
  group('watchList', () {
    test('沒有參數', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.watchList().first;

      SymptomRecordHelper.expectSymptomRecords(results, data, [5, 2, 1, 6, 4, 7, 3, 0]);
    });

    test('catID', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.watchList(catID: data.catIDs[0]).first;

      SymptomRecordHelper.expectSymptomRecords(results, data, [5, 1, 7, 3]);
    });

    test('eventDateFrom', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.watchList(eventDateFrom: DateTime.parse('2026-03-11')).first;

      SymptomRecordHelper.expectSymptomRecords(results, data, [5, 2, 1, 6, 4]);
    });

    test('eventDateTo', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.watchList(eventDateTo: DateTime.parse('2026-03-11')).first;

      SymptomRecordHelper.expectSymptomRecords(results, data, [6, 4, 7, 3, 0]);
    });

    test('symptomType', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final List<SymptomRecord> results = await entity.watchList(symptomType: SymptomType.other).first;

      SymptomRecordHelper.expectSymptomRecords(results, data, [1, 6, 4, 7]);
    });

    test('監聽中新增紀錄', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);
      final List<int> beforeIDs = idsOf(data, [5, 2, 1, 6, 4, 7, 3, 0]);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      expect(resultIDs(await queue.next), equals(beforeIDs));

      // 新增一筆日期最新的紀錄，排在最前面
      final int newID = await SymptomRecordHelper.insertSymptomRecord(db, catID: data.catIDs[0], eventDate: DateTime.parse('2026-03-13'), symptomType: SymptomType.other);

      expect(resultIDs(await queue.next), equals([newID, ...beforeIDs]));
    });

    test('監聽中刪除紀錄', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      expect(resultIDs(await queue.next), equals(idsOf(data, [5, 2, 1, 6, 4, 7, 3, 0])));

      await SymptomRecordHelper.deleteSymptomRecord(db, data.ids[2]);

      expect(resultIDs(await queue.next), equals(idsOf(data, [5, 1, 6, 4, 7, 3, 0])));
    });

    test('監聽 catID，紀錄改成別隻貓後離開條件範圍', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(catID: data.catIDs[0]));
      addTearDown(queue.cancel);

      SymptomRecordHelper.expectSymptomRecords(await queue.next, data, [5, 1, 7, 3]);

      // 把第 1 筆改成第 1 隻貓的紀錄
      await SymptomRecordHelper.updateSymptomRecord(db, data.ids[1], catID: data.catIDs[1]);

      expect(resultIDs(await queue.next), equals(idsOf(data, [5, 7, 3])));
    });

    test('監聽 eventDateFrom，紀錄改日期後進入條件範圍', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(eventDateFrom: DateTime.parse('2026-03-11')));
      addTearDown(queue.cancel);

      SymptomRecordHelper.expectSymptomRecords(await queue.next, data, [5, 2, 1, 6, 4]);

      // 把第 0 筆（2026-03-10）改成 2026-03-11
      await SymptomRecordHelper.updateSymptomRecord(db, data.ids[0], eventDate: DateTime.parse('2026-03-11'));

      expect(resultIDs(await queue.next), equals(idsOf(data, [5, 2, 1, 6, 4, 0])));
    });

    test('監聽 eventDateTo，紀錄改日期後離開條件範圍', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(eventDateTo: DateTime.parse('2026-03-11')));
      addTearDown(queue.cancel);

      SymptomRecordHelper.expectSymptomRecords(await queue.next, data, [6, 4, 7, 3, 0]);

      // 把第 4 筆（2026-03-11）改成 2026-03-12
      await SymptomRecordHelper.updateSymptomRecord(db, data.ids[4], eventDate: DateTime.parse('2026-03-12'));

      expect(resultIDs(await queue.next), equals(idsOf(data, [6, 7, 3, 0])));
    });

    test('監聽 symptomType，紀錄改類型後進入條件範圍', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final SymptomRecordDefaultIDs data = await SymptomRecordHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(symptomType: SymptomType.vomiting));
      addTearDown(queue.cancel);

      SymptomRecordHelper.expectSymptomRecords(await queue.next, data, [5, 2, 3, 0]);

      // 把第 1 筆（other）改成 vomiting
      await SymptomRecordHelper.updateSymptomRecord(db, data.ids[1], symptomType: SymptomType.vomiting);

      expect(resultIDs(await queue.next), equals(idsOf(data, [5, 2, 1, 3, 0])));
    });
  });
}

void testCreate(AppDatabase Function() getDB) {
  group('create', () {
    test('給所有欄位', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');

      final int symRecID = await entity.create(catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'noteA');

      final SymptomRecord? record = await SymptomRecordHelper.querySymptomRecord(db, symRecID);

      SymptomRecordHelper.expectASymptomRecord(record, symRecID: symRecID, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'noteA');
    });

    test('symptomType = other', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');

      final int symRecID = await entity.create(catID: catID, eventDate: eventDate, symptomType: SymptomType.other);

      final SymptomRecord? record = await SymptomRecordHelper.querySymptomRecord(db, symRecID);

      SymptomRecordHelper.expectASymptomRecord(record, symRecID: symRecID, symptomType: SymptomType.other);
    });

    test('without note', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');

      final int symRecID = await entity.create(catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting);

      final SymptomRecord? record = await SymptomRecordHelper.querySymptomRecord(db, symRecID);

      SymptomRecordHelper.expectASymptomRecord(record, symRecID: symRecID, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, nullNote: true);
    });
  });
}

void testUpdate(AppDatabase Function() getDB) {
  group('update', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final int count = await entity.update(9999, note: 'AAAA');

      expect(count, equals(0));
    });

    test('無任何更新內容', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), symptomType: SymptomType.vomiting, note: 'noteA');

      final int count = await entity.update(symRecID);

      expect(count, equals(0));
    });

    test('確認只更新一筆資料', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime eventDate0 = DateTime.parse('2026-03-10');
      final DateTime eventDate1 = DateTime.parse('2026-03-11');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID0 = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: eventDate0, symptomType: SymptomType.vomiting, note: 'noteA');
      final int symRecID1 = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: eventDate1, symptomType: SymptomType.other, note: 'noteB');

      final int count = await entity.update(symRecID0, note: 'updateA');

      expect(count, equals(1));

      final SymptomRecord? record0 = await SymptomRecordHelper.querySymptomRecord(db, symRecID0);
      final SymptomRecord? record1 = await SymptomRecordHelper.querySymptomRecord(db, symRecID1);

      SymptomRecordHelper.expectASymptomRecord(record0, eventDate: eventDate0, symptomType: SymptomType.vomiting, note: 'updateA');
      SymptomRecordHelper.expectASymptomRecord(record1, eventDate: eventDate1, symptomType: SymptomType.other, note: 'noteB');
    });

    test('eventDate', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime updEventDate = DateTime.parse('2026-04-01');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), symptomType: SymptomType.vomiting, note: 'noteA');

      final int count = await entity.update(symRecID, eventDate: updEventDate);

      expect(count, equals(1));

      final SymptomRecord? record = await SymptomRecordHelper.querySymptomRecord(db, symRecID);

      SymptomRecordHelper.expectASymptomRecord(record, symRecID: symRecID, catID: catID, eventDate: updEventDate, symptomType: SymptomType.vomiting, note: 'noteA');
    });

    test('symptomType', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'noteA');

      final int count = await entity.update(symRecID, symptomType: SymptomType.other);

      expect(count, equals(1));

      final SymptomRecord? record = await SymptomRecordHelper.querySymptomRecord(db, symRecID);

      SymptomRecordHelper.expectASymptomRecord(record, symRecID: symRecID, catID: catID, eventDate: eventDate, symptomType: SymptomType.other, note: 'noteA');
    });

    test('note', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'noteA');

      final int count = await entity.update(symRecID, note: 'noteB');

      expect(count, equals(1));

      final SymptomRecord? record = await SymptomRecordHelper.querySymptomRecord(db, symRecID);

      SymptomRecordHelper.expectASymptomRecord(record, symRecID: symRecID, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'noteB');
    });

    test('clearNote', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'noteA');

      final int count = await entity.update(symRecID, clearNote: true);

      expect(count, equals(1));

      final SymptomRecord? record = await SymptomRecordHelper.querySymptomRecord(db, symRecID);

      SymptomRecordHelper.expectASymptomRecord(record, symRecID: symRecID, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, nullNote: true);
    });

    test('note vs clearNote', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);
      final DateTime eventDate = DateTime.parse('2026-03-10');

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'noteA');

      final int count = await entity.update(symRecID, note: 'noteB', clearNote: true);

      expect(count, equals(1));

      final SymptomRecord? record = await SymptomRecordHelper.querySymptomRecord(db, symRecID);

      SymptomRecordHelper.expectASymptomRecord(record, symRecID: symRecID, catID: catID, eventDate: eventDate, symptomType: SymptomType.vomiting, note: 'noteB');
    });
  });
}

void testDelete(AppDatabase Function() getDB) {
  group('delete', () {
    test('刪除存在的資料', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), symptomType: SymptomType.vomiting);

      final int count = await entity.delete(symRecID);
      expect(count, equals(1));

      final SymptomRecord? record = await SymptomRecordHelper.querySymptomRecord(db, symRecID);
      expect(record, isNull);
    });

    test('刪除不存在的資料', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final int count = await entity.delete(99999999);

      expect(count, equals(0));
    });

    test('確認只刪除一筆資料', () async {
      final AppDatabase db = getDB();
      final SymptomRecordEntity entity = SymptomRecordEntity(db);

      final int catID = await CatHelper.insertCat(db, name: 'catA');
      final int symRecID0 = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-10'), symptomType: SymptomType.vomiting);
      final int symRecID1 = await SymptomRecordHelper.insertSymptomRecord(db, catID: catID, eventDate: DateTime.parse('2026-03-11'), symptomType: SymptomType.other);

      final int count = await entity.delete(symRecID0);
      expect(count, equals(1));

      final SymptomRecord? record0 = await SymptomRecordHelper.querySymptomRecord(db, symRecID0);
      expect(record0, isNull);

      final SymptomRecord? record1 = await SymptomRecordHelper.querySymptomRecord(db, symRecID1);
      expect(record1, isNotNull);
    });
  });
}
