import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/care_dimension_helper.dart';
import '../helper/care_dimension_option_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/care_dimension_option_entity.dart';

import 'package:meowlog/constants/care_category.dart';
import 'package:meowlog/models/care_dimension_option.dart';

void main() {
  group('entity/care_dimension_option_entity', () {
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



// query、watchQuery、create、update、delete 測試用的一筆完整資料
const ({String optText, int sortOrder}) fullSeed = (
  optText: 'optA',
  sortOrder: 3
);

// 寫入一個面向，作為選項的外鍵；code 和內建的面向不同，避開 unique 限制
Future<int> insertCareDimension(AppDatabase db) {
  return CareDimensionHelper.insertCareDimension(db, category: CareCategory.feed, code: 'codeA', label: 'labelA');
}

Future<int> insertFullSeed(AppDatabase db, {required int careDimID}) {
  return CareDimensionOptionHelper.insertCareDimensionOption(db,
    careDimID: careDimID,
    optText: fullSeed.optText,
    sortOrder: fullSeed.sortOrder
  );
}

void testQuery(AppDatabase Function() getDB) {
  group('query', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOption? option = await entity.query(99999);

      expect(option, isNull);
    });

    test('一般查詢', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final int careDimID = await insertCareDimension(db);
      int careDimOptID = await insertFullSeed(db, careDimID: careDimID);

      final CareDimensionOption? option = await entity.query(careDimOptID);

      CareDimensionOptionHelper.expectACareDimensionOption(option,
        careDimOptID: careDimOptID,
        careDimID: careDimID,
        optText: fullSeed.optText,
        sortOrder: fullSeed.sortOrder
      );
    });
  });
}

void testWatchQuery(AppDatabase Function() getDB) {
  group('watchQuery', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      await expectLater(entity.watchQuery(999999), emits(isNull));
    });

    test('一般監聽', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final int careDimID = await insertCareDimension(db);
      int careDimOptID = await insertFullSeed(db, careDimID: careDimID);

      await expectLater(
        entity.watchQuery(careDimOptID),
        emits(isA<CareDimensionOption>().having((o) => o.optText, 'optText', fullSeed.optText))
      );
    });

    test('監聽變更資料', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      const String updOptText = 'optB';

      final int careDimID = await insertCareDimension(db);
      int careDimOptID = await insertFullSeed(db, careDimID: careDimID);

      final queue = StreamQueue(entity.watchQuery(careDimOptID));
      addTearDown(queue.cancel);
      CareDimensionOptionHelper.expectACareDimensionOption(await queue.next, optText: fullSeed.optText);
      await CareDimensionOptionHelper.updateCareDimensionOption(db, careDimOptID, optText: updOptText);
      CareDimensionOptionHelper.expectACareDimensionOption(await queue.next, optText: updOptText);
    });

    test('監聽刪除資料', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final int careDimID = await insertCareDimension(db);
      int careDimOptID = await insertFullSeed(db, careDimID: careDimID);

      final queue = StreamQueue(entity.watchQuery(careDimOptID));
      addTearDown(queue.cancel);
      CareDimensionOptionHelper.expectACareDimensionOption(await queue.next, careDimOptID: careDimOptID);
      await CareDimensionOptionHelper.deleteCareDimensionOption(db, careDimOptID);
      expect(await queue.next, isNull);
    });
  });
}

void testList(AppDatabase Function() getDB) {
  group('list', () {
    test('無輸入參數（排序）', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await entity.list();

      // sortOrder 由小到大：0 的第 2、4 筆，1 的第 1、3、5、6 筆，2 的第 0 筆
      // sortOrder 相同時 careDimOptID 由小到大，和寫入順序不同
      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, [2, 4, 1, 3, 5, 6, 0]);
    });

    test('careDimID，面向 0', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await entity.list(careDimID: data.careDimIDs[0]);

      // 第 3、5 筆的 sortOrder 相同
      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, [2, 3, 5, 0]);
    });

    test('careDimID，面向 1', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await entity.list(careDimID: data.careDimIDs[1]);

      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, [4, 1, 6]);
    });

    test('careDimID，沒有選項的面向', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await entity.list(careDimID: data.careDimIDs[2]);

      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, []);
    });

    test('pageSize 有值, pageNo = null', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);
      final int pageSize = 2;

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await entity.list(pageSize: pageSize);

      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, [2, 4]);
    });

    test('pageSize, pageNo 都有值', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);
      final int pageSize = 2, pageNo = 2;

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await entity.list(pageSize: pageSize, pageNo: pageNo);

      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, [1, 3]);
    });
  });
}

void testWatchList(AppDatabase Function() getDB) {
  group('watchList', () {
    test('沒有參數', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await entity.watchList().first;

      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, [2, 4, 1, 3, 5, 6, 0]);
    });

    test('監聽中新增選項', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      CareDimensionOptionHelper.expectCareDimensionOptions(await queue.next, data, [2, 4, 1, 3, 5, 6, 0]);

      // sortOrder = 1，careDimOptID 最大，排在 sortOrder = 1 的最後面
      final int newID = await CareDimensionOptionHelper.insertCareDimensionOption(db, careDimID: data.careDimIDs[0], optText: 'optNew', sortOrder: 1);

      final List<CareDimensionOption> secondList = await queue.next;
      expect(secondList.map((o) => o.careDimOptID).toList(), equals([...[2, 4, 1, 3, 5, 6].map((i) => data.ids[i]), newID, data.ids[0]]));
    });

    test('監聽中刪除選項', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      CareDimensionOptionHelper.expectCareDimensionOptions(await queue.next, data, [2, 4, 1, 3, 5, 6, 0]);

      await CareDimensionOptionHelper.deleteCareDimensionOption(db, data.ids[3]);

      CareDimensionOptionHelper.expectCareDimensionOptions(await queue.next, data, [2, 4, 1, 5, 6, 0]);
    });

    test('監聽 careDimID，新增的資料進入範圍', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(careDimID: data.careDimIDs[0]));
      addTearDown(queue.cancel);

      CareDimensionOptionHelper.expectCareDimensionOptions(await queue.next, data, [2, 3, 5, 0]);

      // sortOrder = 0，排在第 2 筆後面
      final int newID = await CareDimensionOptionHelper.insertCareDimensionOption(db, careDimID: data.careDimIDs[0], optText: 'optNew', sortOrder: 0);

      final List<CareDimensionOption> secondList = await queue.next;
      expect(secondList.map((o) => o.careDimOptID).toList(), equals([data.ids[2], newID, ...[3, 5, 0].map((i) => data.ids[i])]));
    });

    test('監聽 careDimID，刪除的資料離開範圍', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(careDimID: data.careDimIDs[0]));
      addTearDown(queue.cancel);

      CareDimensionOptionHelper.expectCareDimensionOptions(await queue.next, data, [2, 3, 5, 0]);

      await CareDimensionOptionHelper.deleteCareDimensionOption(db, data.ids[5]);

      CareDimensionOptionHelper.expectCareDimensionOptions(await queue.next, data, [2, 3, 0]);
    });

    test('監聽沒有選項的面向，0 筆變 1 筆', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(careDimID: data.careDimIDs[2]));
      addTearDown(queue.cancel);

      CareDimensionOptionHelper.expectCareDimensionOptions(await queue.next, data, []);

      final int newID = await CareDimensionOptionHelper.insertCareDimensionOption(db, careDimID: data.careDimIDs[2], optText: 'optNew', sortOrder: 0);

      final List<CareDimensionOption> secondList = await queue.next;
      expect(secondList.map((o) => o.careDimOptID).toList(), equals([newID]));
    });
  });
}

void testCreate(AppDatabase Function() getDB) {
  group('create', () {
    test('給所有欄位', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final int careDimID = await insertCareDimension(db);

      int careDimOptID = await entity.create(
        careDimID: careDimID,
        optText: fullSeed.optText,
        sortOrder: fullSeed.sortOrder
      );

      CareDimensionOption? option = await CareDimensionOptionHelper.queryCareDimensionOption(db, careDimOptID);

      CareDimensionOptionHelper.expectACareDimensionOption(option,
        careDimOptID: careDimOptID,
        careDimID: careDimID,
        optText: fullSeed.optText,
        sortOrder: fullSeed.sortOrder
      );
    });
  });
}

void testUpdate(AppDatabase Function() getDB) {
  group('update', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      int count = await entity.update(9999, optText: 'AAAA');

      expect(count, equals(0));
    });

    test('無任何更新內容', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final int careDimID = await insertCareDimension(db);
      int careDimOptID = await insertFullSeed(db, careDimID: careDimID);

      int count = await entity.update(careDimOptID);

      expect(count, equals(0));
    });

    test('確認只更新一筆資料', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      const String updOptText = 'optB';

      final int careDimID = await insertCareDimension(db);
      int careDimOptID0 = await insertFullSeed(db, careDimID: careDimID);
      int careDimOptID1 = await insertFullSeed(db, careDimID: careDimID);

      int count = await entity.update(careDimOptID0, optText: updOptText);

      expect(count, equals(1));

      CareDimensionOptionHelper.expectACareDimensionOption(await CareDimensionOptionHelper.queryCareDimensionOption(db, careDimOptID0), optText: updOptText);
      CareDimensionOptionHelper.expectACareDimensionOption(await CareDimensionOptionHelper.queryCareDimensionOption(db, careDimOptID1), optText: fullSeed.optText);
    });

    test('optText', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      const String updOptText = 'optB';

      final int careDimID = await insertCareDimension(db);
      int careDimOptID = await insertFullSeed(db, careDimID: careDimID);

      final int count = await entity.update(careDimOptID, optText: updOptText);

      expect(count, equals(1));

      CareDimensionOptionHelper.expectACareDimensionOption(await CareDimensionOptionHelper.queryCareDimensionOption(db, careDimOptID),
        careDimID: careDimID,
        optText: updOptText,
        sortOrder: fullSeed.sortOrder
      );
    });

    test('sortOrder', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      const int updSortOrder = 7;

      final int careDimID = await insertCareDimension(db);
      int careDimOptID = await insertFullSeed(db, careDimID: careDimID);

      final int count = await entity.update(careDimOptID, sortOrder: updSortOrder);

      expect(count, equals(1));

      CareDimensionOptionHelper.expectACareDimensionOption(await CareDimensionOptionHelper.queryCareDimensionOption(db, careDimOptID),
        careDimID: careDimID,
        optText: fullSeed.optText,
        sortOrder: updSortOrder
      );
    });
  });
}

void testDelete(AppDatabase Function() getDB) {
  group('delete', () {
    test('刪除存在的資料', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final int careDimID = await insertCareDimension(db);
      int careDimOptID = await insertFullSeed(db, careDimID: careDimID);

      final int count = await entity.delete(careDimOptID);
      expect(count, equals(1));

      expect(await CareDimensionOptionHelper.queryCareDimensionOption(db, careDimOptID), isNull);
    });

    test('刪除不存在的資料', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      int count = await entity.delete(99999999);

      expect(count, equals(0));
    });

    test('確認只刪除一筆資料', () async {
      final AppDatabase db = getDB();
      final CareDimensionOptionEntity entity = CareDimensionOptionEntity(db);

      final int careDimID = await insertCareDimension(db);
      int careDimOptID0 = await insertFullSeed(db, careDimID: careDimID);
      int careDimOptID1 = await insertFullSeed(db, careDimID: careDimID);

      final int count = await entity.delete(careDimOptID0);
      expect(count, equals(1));

      expect(await CareDimensionOptionHelper.queryCareDimensionOption(db, careDimOptID0), isNull);
      expect(await CareDimensionOptionHelper.queryCareDimensionOption(db, careDimOptID1), isNotNull);
    });
  });
}
