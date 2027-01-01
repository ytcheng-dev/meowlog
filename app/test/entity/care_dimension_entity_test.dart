import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/care_dimension_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/care_dimension_entity.dart';

import 'package:meowlog/constants/care_category.dart';
import 'package:meowlog/models/care_dimension.dart';

void main() {
  group('entity/care_dimension_entity', () {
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
  });
}



void testQuery(AppDatabase Function() getDB) {
  group('query', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      await CareDimensionHelper.setDefaultData(db);

      final CareDimension? careDimension = await entity.query(99999);

      expect(careDimension, isNull);
    });

    test('一般查詢', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);
      final CareDimensionSeed target = CareDimensionHelper.defaultCareDimensions[2];

      final CareDimension? careDimension = await entity.query(ids[2]);

      CareDimensionHelper.expectACareDimension(careDimension, careDimID: ids[2], category: target.category, code: target.code, label: target.label);
    });
  });
}

void testWatchQuery(AppDatabase Function() getDB) {
  group('watchQuery', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      await CareDimensionHelper.setDefaultData(db);

      await expectLater(
        entity.watchQuery(99999),
        emits(isNull)
      );
    });

    test('一般監聽', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);
      final CareDimensionSeed target = CareDimensionHelper.defaultCareDimensions[2];

      final CareDimension? careDimension = await entity.watchQuery(ids[2]).first;

      CareDimensionHelper.expectACareDimension(careDimension, careDimID: ids[2], category: target.category, code: target.code, label: target.label);
    });

    test('監聽變更資料', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      const String updLabel = 'labelX';

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);
      final CareDimensionSeed target = CareDimensionHelper.defaultCareDimensions[2];

      final queue = StreamQueue(entity.watchQuery(ids[2]));
      addTearDown(queue.cancel);
      CareDimensionHelper.expectACareDimension(await queue.next, careDimID: ids[2], label: target.label);
      await CareDimensionHelper.updateCareDimension(db, ids[2], label: updLabel);
      CareDimensionHelper.expectACareDimension(await queue.next, careDimID: ids[2], label: updLabel);
    });

    test('監聽刪除資料', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchQuery(ids[2]));
      addTearDown(queue.cancel);
      CareDimensionHelper.expectACareDimension(await queue.next, careDimID: ids[2]);
      await CareDimensionHelper.deleteCareDimension(db, ids[2]);
      expect(await queue.next, isNull);
    });
  });
}

void testList(AppDatabase Function() getDB) {
  group('list', () {
    test('無輸入參數', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await entity.list();

      CareDimensionHelper.expectCareDimensions(results, ids, [0, 1, 2, 3, 4, 5]);
    });

    test('category = feed', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await entity.list(category: CareCategory.feed);

      // defaultCareDimensions 中 feed 的是第 0、2、5 筆
      CareDimensionHelper.expectCareDimensions(results, ids, [0, 2, 5]);
    });

    test('category = excretion', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await entity.list(category: CareCategory.excretion);

      // defaultCareDimensions 中 excretion 的是第 1、4 筆
      CareDimensionHelper.expectCareDimensions(results, ids, [1, 4]);
    });

    test('category = water', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await entity.list(category: CareCategory.water);

      // defaultCareDimensions 中 water 的是第 3 筆
      CareDimensionHelper.expectCareDimensions(results, ids, [3]);
    });

    test('code = code1（兩個類別都有）', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await entity.list(code: 'code1');

      // defaultCareDimensions 中 code1 的是第 0 筆（feed）、第 1 筆（excretion）
      CareDimensionHelper.expectCareDimensions(results, ids, [0, 1]);
    });

    test('category = feed, code = code1', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await entity.list(category: CareCategory.feed, code: 'code1');

      CareDimensionHelper.expectCareDimensions(results, ids, [0]);
    });

    test('category = water, code = code1（code 存在，但不在這個類別）', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await entity.list(category: CareCategory.water, code: 'code1');

      CareDimensionHelper.expectCareDimensions(results, ids, []);
    });

    test('pageSize 有值, pageNo = null', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);
      final int pageSize = 2;
      final List<int> expectedIndexes = [0, 1];

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await entity.list(pageSize: pageSize);

      CareDimensionHelper.expectCareDimensions(results, ids, expectedIndexes);
    });

    test('pageSize, pageNo 都有值', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);
      final int pageSize = 2, pageNo = 2;
      final List<int> expectedIndexes = [2, 3];

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await entity.list(pageSize: pageSize, pageNo: pageNo);

      CareDimensionHelper.expectCareDimensions(results, ids, expectedIndexes);
    });
  });
}

void testWatchList(AppDatabase Function() getDB) {
  group('watchList', () {
    test('沒有參數', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await entity.watchList().first;

      CareDimensionHelper.expectCareDimensions(results, ids, [0, 1, 2, 3, 4, 5]);
    });

    test('監聽中新增面向', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);
      final List<int> beforeIDs = [...ids];  // 複製一份，之後改 ids 不會影響它

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      final firstList = await queue.next;

      ids.add(await CareDimensionHelper.insertCareDimension(db, category: CareCategory.water, code: 'code6', label: 'label7'));
      final secondList = await queue.next;

      expect(firstList.map((c) => c.careDimID).toList(), equals(beforeIDs));  // 新增前：原本的面向
      expect(secondList.map((c) => c.careDimID).toList(), equals(ids));       // 新增後：多了 code6，排在最後
    });

    test('監聽中刪除面向', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);
      final List<int> afterIDs = [...ids]..removeLast();  // 預期刪掉最後一筆

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      final firstList = await queue.next;

      await CareDimensionHelper.deleteCareDimension(db, ids.last);
      final secondList = await queue.next;

      expect(firstList.map((c) => c.careDimID).toList(), equals(ids));
      expect(secondList.map((c) => c.careDimID).toList(), equals(afterIDs));
    });

    test('監聽 category = feed（進入範圍）', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(category: CareCategory.feed));
      addTearDown(queue.cancel);

      // 變動前：defaultCareDimensions 中 feed 的是第 0、2、5 筆
      CareDimensionHelper.expectCareDimensions(await queue.next, ids, [0, 2, 5]);

      // 把第 3 筆（water, code3）改成 feed；feed 沒有 code3，不違反 unique
      await CareDimensionHelper.updateCareDimension(db, ids[3], category: CareCategory.feed);

      // 變動後：多了第 3 筆；第 3 筆的 category 已和 defaultCareDimensions 不同，所以只比對 careDimID
      final List<CareDimension> secondList = await queue.next;
      expect(secondList.map((c) => c.careDimID).toList(), equals([0, 2, 3, 5].map((i) => ids[i]).toList()));
    });

    test('監聽 code = code1（離開範圍）', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(code: 'code1'));
      addTearDown(queue.cancel);

      // 變動前：defaultCareDimensions 中 code1 的是第 0、1 筆
      CareDimensionHelper.expectCareDimensions(await queue.next, ids, [0, 1]);

      // 把第 1 筆（excretion, code1）的 code 改成 code9
      await CareDimensionHelper.updateCareDimension(db, ids[1], code: 'code9');

      // 變動後：少了第 1 筆
      final List<CareDimension> secondList = await queue.next;
      expect(secondList.map((c) => c.careDimID).toList(), equals([0].map((i) => ids[i]).toList()));
    });

    test('監聽 category = feed, code = code1（離開範圍）', () async {
      final AppDatabase db = getDB();
      final CareDimensionEntity entity = CareDimensionEntity(db);

      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(category: CareCategory.feed, code: 'code1'));
      addTearDown(queue.cancel);

      // 變動前：第 0 筆
      CareDimensionHelper.expectCareDimensions(await queue.next, ids, [0]);

      // 把第 0 筆（feed, code1）改成 water；water 沒有 code1，不違反 unique
      await CareDimensionHelper.updateCareDimension(db, ids[0], category: CareCategory.water);

      // 變動後：空列表
      final List<CareDimension> secondList = await queue.next;
      expect(secondList, isEmpty);
    });
  });
}
