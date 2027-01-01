import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/cat_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/cat_entity.dart';

import 'package:meowlog/models/cat.dart';

void main() {
  group('entity/cat_entity', () {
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



void testQuery(AppDatabase Function() getDB) {
  group('query', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();

      final CatEntity entity = CatEntity(db);

      final Cat? cat = await entity.query(99999);

      expect(cat, isNull);
    });

    test('一般查詢', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      const String targetName = 'testA';

      int catID = await CatHelper.insertCat(db, name: targetName);

      final Cat? cat = await entity.query(catID);

      CatHelper.expectACat(cat, catID: catID, name: targetName);
    });
  });
}

void testWatchQuery(AppDatabase Function() getDB) {
  group('watchQuery', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();

      final CatEntity entity = CatEntity(db);

      final done = expectLater(
        entity.watchQuery(999999),
        emitsInOrder([
          isNull
        ])
      );

      await done;
    });

    test('一般監聽', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      const String name1 = 'NameA';

      int catID = await CatHelper.insertCat(db, name: name1);

      await expectLater(
        entity.watchQuery(catID),
        emits(isA<Cat>().having((c) => c.name, 'name', name1))
      );
    });

    test('監聽變更資料', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      const String name1 = 'NameA',
                   name2 = 'NameB';

      int catID = await CatHelper.insertCat(db, name: name1);

      final queue = StreamQueue(entity.watchQuery(catID));
      addTearDown(queue.cancel);
      CatHelper.expectACat(await queue.next, name: name1);
      await CatHelper.updateCat(db, catID, name: name2);
      CatHelper.expectACat(await queue.next, name: name2);
    });

    test('監聽刪除資料', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      const String name1 = 'NameA';

      int catID = await CatHelper.insertCat(db, name: name1);

      final queue = StreamQueue(entity.watchQuery(catID));
      addTearDown(queue.cancel);
      CatHelper.expectACat(await queue.next, name: name1);
      await CatHelper.deleteCat(db, catID);
      expect(await queue.next, isNull);
    });
  });
}

void testList(AppDatabase Function() getDB) {
  group('list', () {
    test('無輸入參數', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      
      final List<int> ids = await CatHelper.setDefaultData(db);

      final List<Cat> results = await entity.list();

      CatHelper.expectCats(results, ids, List.generate(CatHelper.defaultCats.length, (i) => i));
    });

    test('isArchived = true', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      
      final List<int> ids = await CatHelper.setDefaultData(db);

      final List<Cat> results = await entity.list(isArchived: true);

      // defaultCats 中已封存的是第 0、2、4、6、8 隻
      CatHelper.expectCats(results, ids, [0, 2, 4, 6, 8]);
    });

    test('isArchived = false', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      
      final List<int> ids = await CatHelper.setDefaultData(db);

      final List<Cat> results = await entity.list(isArchived: false);

      // defaultCats 中未封存的是第 1、3、5、7、9 隻
      CatHelper.expectCats(results, ids, [1, 3, 5, 7, 9]);
    });

    test('pageSize 有值, pageNo = null', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      final int pageSize = 3;
      final List<int> expectedIndexes = [0,1,2];
      
      final List<int> ids = await CatHelper.setDefaultData(db);

      final List<Cat> results = await entity.list(pageSize: pageSize);

      CatHelper.expectCats(results, ids, expectedIndexes);
    });

    test('pageSize, pageNo 都有值', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      final int pageSize = 3, pageNo = 2;
      final List<int> expectedIndexes = [3, 4, 5];
      
      final List<int> ids = await CatHelper.setDefaultData(db);

      final List<Cat> results = await entity.list(pageSize: pageSize, pageNo: pageNo);

      CatHelper.expectCats(results, ids, expectedIndexes);
    });
  });
}

void testWatchList(AppDatabase Function() getDB) {
  group('watchList', () {
    test('沒有參數', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      
      final List<int> ids = await CatHelper.setDefaultData(db);

      final List<Cat> results = await entity.watchList().first;

      CatHelper.expectCats(results, ids, List.generate(CatHelper.defaultCats.length, (i) => i));
    });

    test('監聽中新增貓', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      
      final List<int> ids = await CatHelper.setDefaultData(db);
      final List<int> beforeIDs = [...ids];  // 複製一份，之後改 ids 不會影響它

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      final firstList = await queue.next;

      ids.add(await CatHelper.insertCat(db, name: 'testA'));
      final secondList = await queue.next;

      expect(firstList.map((c) => c.catID).toList(), equals(beforeIDs));  // 新增前：原本的貓
      expect(secondList.map((c) => c.catID).toList(), equals(ids));       // 新增後：多了 testA，排在最後
    });

    test('監聽中刪除貓', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      
      final List<int> ids = await CatHelper.setDefaultData(db);
      final List<int> afterIDs = [...ids]..removeLast();  // 預期刪掉最後一隻

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      final firstList = await queue.next;

      await CatHelper.deleteCat(db, ids.last);
      final secondList = await queue.next;

      expect(firstList.map((c) => c.catID).toList(), equals(ids));
      expect(secondList.map((c) => c.catID).toList(), equals(afterIDs));
    });

    test('監聽 isArchived = true', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      
      final List<int> ids = await CatHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(isArchived: true));
      addTearDown(queue.cancel);

      // 變動前：defaultCats 中已封存的是第 0、2、4、6、8 隻
      CatHelper.expectCats(await queue.next, ids, [0, 2, 4, 6, 8]);

      // 把第 1 隻（未封存）改成封存
      await CatHelper.updateCat(db, ids[1], isArchived: true);

      // 變動後：多了第 1 隻；第 1 隻的 isArchived 已和 defaultCats 不同，所以只比對 catID
      final List<Cat> secondList = await queue.next;
      expect(secondList.map((c) => c.catID).toList(), equals([0, 1, 2, 4, 6, 8].map((i) => ids[i]).toList()));
    });

    test('監聽 isArchived = false', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      
      final List<int> ids = await CatHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(isArchived: false));
      addTearDown(queue.cancel);

      // 變動前：defaultCats 中未封存的是第 1、3、5、7、9 隻
      CatHelper.expectCats(await queue.next, ids, [1, 3, 5, 7, 9]);

      // 把第 0 隻（已封存）改成未封存
      await CatHelper.updateCat(db, ids[0], isArchived: false);

      // 變動後：多了第 0 隻；第 0 隻的 isArchived 已和 defaultCats 不同，所以只比對 catID
      final List<Cat> secondList = await queue.next;
      expect(secondList.map((c) => c.catID).toList(), equals([0, 1, 3, 5, 7, 9].map((i) => ids[i]).toList()));
    });
  });
}

void testCreate(AppDatabase Function() getDB) {
  group('create', () {
    test('一般寫入(isArchived = true)', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      const String name = 'testA';
      final DateTime birthDate = DateTime.parse('2026-01-01');
      final bool isArchived = true;

      int catID = await entity.create(name: name, birthDate: birthDate, isArchived: isArchived);

      Cat? cat = await CatHelper.queryCat(db, catID);

      CatHelper.expectACat(cat, catID: catID, name: name, birthDate: birthDate, isArchived: isArchived);
    });

    test('without isArchived', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      const String name = 'testA';
      final DateTime birthDate = DateTime.parse('2026-01-01');

      int catID = await entity.create(name: name, birthDate: birthDate);

      Cat? cat = await CatHelper.queryCat(db, catID);

      CatHelper.expectACat(cat, catID: catID, name: name, birthDate: birthDate, isArchived: false);
    });

    test('without birthDate', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      final String name = 'testA';
      final bool isArchived = true;

      int catID = await entity.create(name: name, isArchived: isArchived);

      Cat? cat = await CatHelper.queryCat(db, catID);

      CatHelper.expectACat(cat, catID: catID, name: name, isArchived: isArchived, nullBirthDate: true);
    });
  });
}

void testUpdate(AppDatabase Function() getDB) {
  group('update', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      
      int count = await entity.update(9999, name: 'AAAA');

      expect(count, equals(0));
    });

    test('無任何更新內容', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);
      const String name = 'testA';
      final DateTime birthDate = DateTime.parse('2026-01-01');

      int catID = await entity.create(name: name, birthDate: birthDate);

      int count = await entity.update(catID);

      expect(count, equals(0));
    });

    test('確認只更新一筆資料', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      final seeds = [
        (name: 'testA', birthDate: DateTime.parse('2026-01-01')),
        (name: 'testB', birthDate: DateTime.parse('2026-10-01')),
      ];

      const String updateName = 'updateA';

      int catID0 = await CatHelper.insertCat(db, name: seeds[0].name, birthDate: seeds[0].birthDate);      
      int catID1 = await CatHelper.insertCat(db, name: seeds[1].name, birthDate: seeds[1].birthDate);

      int count = await entity.update(catID0, name: updateName);

      expect(count, equals(1));

      Cat? cat0 = await CatHelper.queryCat(db, catID0);
      Cat? cat1 = await CatHelper.queryCat(db, catID1);

      CatHelper.expectACat(cat0, name: updateName, birthDate: seeds[0].birthDate);
      CatHelper.expectACat(cat1, name: seeds[1].name, birthDate: seeds[1].birthDate);
      
    });

    test('name', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      final seed = (name: 'testA', birthDate: DateTime.parse('2026-01-01'));

      const String updateName = 'updateA';

      int catID = await CatHelper.insertCat(db, name: seed.name, birthDate: seed.birthDate);

      final int count = await entity.update(catID, name: updateName);

      expect(count, equals(1));

      Cat? cat = await CatHelper.queryCat(db, catID);

      CatHelper.expectACat(cat, catID: catID, name: updateName, birthDate: seed.birthDate, isArchived: false);
    });

    test('birthDate', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      final seed = (name: 'testA', birthDate: DateTime.parse('2026-01-01'));

      final DateTime updBirthDate = DateTime.parse('2026-10-21');

      int catID = await CatHelper.insertCat(db, name: seed.name, birthDate: seed.birthDate);

      final int count = await entity.update(catID, birthDate: updBirthDate);

      expect(count, equals(1));

      Cat? cat = await CatHelper.queryCat(db, catID);

      CatHelper.expectACat(cat, catID: catID, name: seed.name, birthDate: updBirthDate, isArchived: false);
    });

    test('clearBirthDate', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      final seed = (name: 'testA', birthDate: DateTime.parse('2026-01-01'));

      int catID = await CatHelper.insertCat(db, name: seed.name, birthDate: seed.birthDate);

      final int count = await entity.update(catID, clearBirthDate: true);

      expect(count, equals(1));

      Cat? cat = await CatHelper.queryCat(db, catID);

      CatHelper.expectACat(cat, catID: catID, name: seed.name, nullBirthDate: true, isArchived: false);
    });

    test('birthDate vs clearBirthDate', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      final seed = (name: 'testA', birthDate: DateTime.parse('2026-01-01'));

      final DateTime updBirthDate = DateTime.parse('2026-10-21');

      int catID = await CatHelper.insertCat(db, name: seed.name, birthDate: seed.birthDate);

      final int count = await entity.update(catID, birthDate: updBirthDate, clearBirthDate: true);

      expect(count, equals(1));

      Cat? cat = await CatHelper.queryCat(db, catID);

      CatHelper.expectACat(cat, catID: catID, name: seed.name, birthDate: updBirthDate, isArchived: false);
    });

    test('isArchived', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      final seed = (name: 'testA', birthDate: DateTime.parse('2026-01-01'));

      final bool updIsArchived = true;

      int catID = await CatHelper.insertCat(db, name: seed.name, birthDate: seed.birthDate);

      final int count = await entity.update(catID, isArchived: updIsArchived);

      expect(count, equals(1));

      Cat? cat = await CatHelper.queryCat(db, catID);

      CatHelper.expectACat(cat, catID: catID, name: seed.name, birthDate: seed.birthDate, isArchived: updIsArchived);
    });
  });
}

void testDelete(AppDatabase Function() getDB) {
  group('delete', () {
    test('刪除存在的資料', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      final seed = (name: 'testA', birthDate: DateTime.parse('2026-01-01'));

      int catID = await CatHelper.insertCat(db, name: seed.name, birthDate: seed.birthDate);

      final int count = await entity.delete(catID);
      expect(count, equals(1));

      Cat? cat = await CatHelper.queryCat(db, catID);
      expect(cat, isNull);
    });

    test('刪除不存在的資料', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      int count = await entity.delete(99999999);

      expect(count, equals(0));
    });

    test('確認只刪除一筆資料', () async {
      final AppDatabase db = getDB();
      final CatEntity entity = CatEntity(db);

      final seeds = [
        (name: 'testA', birthDate: DateTime.parse('2026-01-01')),
        (name: 'testB', birthDate: DateTime.parse('2026-10-01')),
      ];

      int catID0 = await CatHelper.insertCat(db, name: seeds[0].name, birthDate: seeds[0].birthDate);
      int catID1 = await CatHelper.insertCat(db, name: seeds[1].name, birthDate: seeds[1].birthDate);

      final int count = await entity.delete(catID0);
      expect(count, equals(1));

      Cat? cat0 = await CatHelper.queryCat(db, catID0);
      expect(cat0, isNull);

      Cat? cat1 = await CatHelper.queryCat(db, catID1);
      expect(cat1, isNotNull);
    });
  });
}