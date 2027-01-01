import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/cat_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/cat_entity.dart';

import 'package:meowlog/api/cat_api.dart';

import 'package:meowlog/models/cat.dart';

void main() {
  group('api/cat_api', () {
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
    testUpdate(getDB);
    testSetArchived(getDB);
    testDelete(getDB);
    testView(getDB);
    testWatchView(getDB);
    testWatchList(getDB);
  });
}

void testCreate(AppDatabase Function() getDB) {
  group('create', () {
    test('name', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 

      int catID = await api.create(name: name);

      Cat? res = await CatHelper.queryCat(db, catID);

      expect(res, isNotNull);
      CatHelper.expectACat(res!, name: name, nullBirthDate: true, isArchived: false);
    });

    test('name = 空白字串', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = '  '; 

      await expectLater(
        () => api.create(name: name),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidName))
      );
    });

    test('name = 空字串', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        () => api.create(name: ''),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidName))
      );
    });

    test('name = 前後有空字串', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = ' test '; 

      int catID = await api.create(name: name);

      Cat? res = await CatHelper.queryCat(db, catID);

      expect(res, isNotNull);
      CatHelper.expectACat(res!, name: name.trim(), nullBirthDate: true, isArchived: false);
    });

    test('沒有 birthDate', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 

      int catID = await api.create(name: name);

      Cat? res = await CatHelper.queryCat(db, catID);

      expect(res, isNotNull);
      CatHelper.expectACat(res!, name: name, nullBirthDate: true, isArchived: false);
    });

    test('birthDate', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 
      final DateTime birthDate = DateTime.parse('2026-01-01');

      int catID = await api.create(name: name, birthDate: birthDate);

      Cat? res = await CatHelper.queryCat(db, catID);

      expect(res, isNotNull);
      CatHelper.expectACat(res!, name: name, birthDate: birthDate, isArchived: false);
    });
  });
}

void testUpdate(AppDatabase Function() getDB) {
  group('update', () {
    test('catID <= 0', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        () => api.update(-100),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });

    test('catID 不存在', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        () => api.update(123444, name: 'test'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });

    test('name 是空字串', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 
      final DateTime birthDate = DateTime.parse('2026-01-01');

      int catID = await CatHelper.insertCat(db, name: name, birthDate: birthDate);

      await expectLater(
        () => api.update(catID, name: ''),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidName))
      );
    });

    test('name 前後有空白', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 
      final DateTime birthDate = DateTime.parse('2026-01-01');
      const String updateName = ' updateTest ';

      int catID = await CatHelper.insertCat(db, name: name, birthDate: birthDate);
      Cat? cat = await CatHelper.queryCat(db, catID);
      CatHelper.expectACat(cat, name: name, birthDate: birthDate);

      await api.update(catID, name: updateName);
      Cat? updCat = await CatHelper.queryCat(db, catID);
      CatHelper.expectACat(updCat, name: updateName.trim(), birthDate: birthDate);
    });

    test('birthDate', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 
      final DateTime birthDate = DateTime.parse('2026-01-01');
      final DateTime updBirthDate = DateTime.parse('2026-10-30');

      int catID = await CatHelper.insertCat(db, name: name, birthDate: birthDate);
      Cat? cat = await CatHelper.queryCat(db, catID);
      CatHelper.expectACat(cat, name: name, birthDate: birthDate);

      await api.update(catID, birthDate: updBirthDate);
      Cat? updCat = await CatHelper.queryCat(db, catID);
      CatHelper.expectACat(updCat, name: name, birthDate: updBirthDate);
    });

    test('clearBirthDate', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 
      final DateTime birthDate = DateTime.parse('2026-01-01');

      int catID = await CatHelper.insertCat(db, name: name, birthDate: birthDate);
      Cat? cat = await CatHelper.queryCat(db, catID);
      CatHelper.expectACat(cat, name: name, birthDate: birthDate);

      await api.update(catID, clearBirthDate: true);
      Cat? updCat = await CatHelper.queryCat(db, catID);
      CatHelper.expectACat(updCat, name: name, nullBirthDate: true);
    });

    test('同時輸入 birthDate, clearBirthDate', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 
      final DateTime birthDate = DateTime.parse('2026-01-01');

      int catID = await CatHelper.insertCat(db, name: name, birthDate: birthDate);
      
      await expectLater(
        () => api.update(catID, birthDate: birthDate, clearBirthDate: true),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.birthDateConflict))
      );
    });

    test('沒有輸入欄位', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 
      final DateTime birthDate = DateTime.parse('2026-01-01');

      int catID = await CatHelper.insertCat(db, name: name, birthDate: birthDate);
      
      await expectLater(
        () => api.update(catID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.noFieldToUpdate))
      );
    });
  });
}

void testSetArchived(AppDatabase Function() getDB) {
  group('setArchived', () {
    test('catID <= 0', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        () => api.setArchived(-100, isArchived: true),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });

    test('catID 不存在', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        () => api.setArchived(123444, isArchived: true),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });

    test('對已封存的貓操作封存', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 

      int catID = await CatHelper.insertCat(db, name: name, isArchived: true);
      Cat? cat = await CatHelper.queryCat(db, catID);
      expect(cat, isNotNull);
      expect(cat!.isArchived, isTrue);

      await expectLater(
        () => api.setArchived(catID, isArchived: true),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.alreadyArchived))
      );
    });

    test('對未封存的貓操作取消封存', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 

      int catID = await CatHelper.insertCat(db, name: name);
      Cat? cat = await CatHelper.queryCat(db, catID);
      expect(cat, isNotNull);
      expect(cat!.isArchived, isFalse);

      await expectLater(
        () => api.setArchived(catID, isArchived: false),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.notArchived))
      );
    });

    test('設定封存', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 

      int catID = await CatHelper.insertCat(db, name: name);
      Cat? cat = await CatHelper.queryCat(db, catID);
      expect(cat, isNotNull);
      expect(cat!.isArchived, isFalse);

      await api.setArchived(catID, isArchived: true);

      Cat? updCat = await CatHelper.queryCat(db, catID);
      expect(updCat, isNotNull);
      expect(updCat!.isArchived, isTrue);
    });

    test('取消封存', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 

      int catID = await CatHelper.insertCat(db, name: name, isArchived: true);
      Cat? cat = await CatHelper.queryCat(db, catID);
      expect(cat, isNotNull);
      expect(cat!.isArchived, isTrue);

      await api.setArchived(catID, isArchived: false);

      Cat? updCat = await CatHelper.queryCat(db, catID);
      expect(updCat, isNotNull);
      expect(updCat!.isArchived, isFalse);
    });
  });
}

void testDelete(AppDatabase Function() getDB) {
  group('delete', () {
    test('catID <= 0', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        () => api.delete(-100),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });

    test('catID 不存在', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        () => api.delete(123444),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });

    test('刪除', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      const String name = 'test'; 

      int catID = await CatHelper.insertCat(db, name: name, isArchived: true);
      Cat? cat = await CatHelper.queryCat(db, catID);
      expect(cat, isNotNull);

      await api.delete(catID);

      Cat? delCat = await CatHelper.queryCat(db, catID);
      expect(delCat, isNull);
    });
  });  
}

void testView(AppDatabase Function() getDB) {
  group('view', () {
    test('catID <= 0', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        () => api.view(-100),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });

    test('catID 不存在', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        () => api.view(123444),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });

    test('一般讀取', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      const String name = 'test';
      final DateTime birthDate = DateTime.parse('2026-01-01');

      await CatHelper.setDefaultData(db);
      int catID = await CatHelper.insertCat(db, name: name, birthDate: birthDate, isArchived: true);

      CatHelper.expectACat(await api.view(catID), catID: catID, name: name, birthDate: birthDate, isArchived: true);
    });
  });
}

void testWatchView(AppDatabase Function() getDB) {
  group('watchView', () {
    test('catID <= 0', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        api.watchView(-100),
        emitsError(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });

    test('catID 不存在', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      await expectLater(
        api.watchView(123444),
        emitsError(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });

    test('一般監聽', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      const String name = 'test';

      int catID = await CatHelper.insertCat(db, name: name, isArchived: true);
      Cat? cat = await CatHelper.queryCat(db, catID);
      expect(cat, isNotNull);

      await expectLater(
        api.watchView(catID),
        emits(isA<Cat>().having((c) => c.name, 'name', name))
      );
    });
    
    test('監聽中修改', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      const String name = 'test', updName = 'updateTest';

      int catID = await CatHelper.insertCat(db, name: name, isArchived: true);
      Cat? cat = await CatHelper.queryCat(db, catID);
      expect(cat, isNotNull);

      final queue = StreamQueue(api.watchView(catID));
      addTearDown(queue.cancel);
      CatHelper.expectACat(await queue.next, name: name);
      await CatHelper.updateCat(db, catID, name: updName);
      CatHelper.expectACat(await queue.next, name: updName);
    });

    test('監聽中刪除', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      const String name = 'test';

      int catID = await CatHelper.insertCat(db, name: name, isArchived: true);
      Cat? cat = await CatHelper.queryCat(db, catID);
      expect(cat, isNotNull);

      final queue = StreamQueue(api.watchView(catID));
      addTearDown(queue.cancel);
      CatHelper.expectACat(await queue.next, name: name);
      await CatHelper.deleteCat(db, catID);
      await expectLater(
        queue.next,
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CatErrorCode.invalidID))
      );
    });
  });
}

void testWatchList(AppDatabase Function() getDB) {
  group('watchList', () {
    test('沒有輸入', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));

      final List<int> ids = await CatHelper.setDefaultData(db);

      final List<Cat> results = await api.watchList().first;

      CatHelper.expectCats(results, ids, List.generate(CatHelper.defaultCats.length, (i) => i));
    });

    test('監聽 isArchived = true', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      
      final List<int> ids = await CatHelper.setDefaultData(db);

      final queue = StreamQueue(api.watchList(isArchived: true));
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
      final CatApi api = CatApi(CatEntity(db));
      
      final List<int> ids = await CatHelper.setDefaultData(db);

      final queue = StreamQueue(api.watchList(isArchived: false));
      addTearDown(queue.cancel);

      // 變動前：defaultCats 中未封存的是第 1、3、5、7、9 隻
      CatHelper.expectCats(await queue.next, ids, [1, 3, 5, 7, 9]);

      // 把第 0 隻（已封存）改成未封存
      await CatHelper.updateCat(db, ids[0], isArchived: false);

      // 變動後：多了第 0 隻；第 0 隻的 isArchived 已和 defaultCats 不同，所以只比對 catID
      final List<Cat> secondList = await queue.next;
      expect(secondList.map((c) => c.catID).toList(), equals([0, 1, 3, 5, 7, 9].map((i) => ids[i]).toList()));
    });

    test('監聽中新增', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      
      final List<int> ids = await CatHelper.setDefaultData(db);
      final List<int> beforeIDs = [...ids];  // 複製一份，之後改 ids 不會影響它

      final queue = StreamQueue(api.watchList());
      addTearDown(queue.cancel);

      final firstList = await queue.next;

      ids.add(await CatHelper.insertCat(db, name: 'testA'));
      final secondList = await queue.next;

      expect(firstList.map((c) => c.catID).toList(), equals(beforeIDs));  // 新增前：原本的貓
      expect(secondList.map((c) => c.catID).toList(), equals(ids));       // 新增後：多了 testA，排在最後
    });

    test('監聽中刪除', () async {
      final AppDatabase db = getDB();
      final CatApi api = CatApi(CatEntity(db));
      
      final List<int> ids = await CatHelper.setDefaultData(db);
      final List<int> afterIDs = [...ids]..removeLast();  // 預期刪掉最後一隻

      final queue = StreamQueue(api.watchList());
      addTearDown(queue.cancel);

      final firstList = await queue.next;

      await CatHelper.deleteCat(db, ids.last);
      final secondList = await queue.next;

      expect(firstList.map((c) => c.catID).toList(), equals(ids));
      expect(secondList.map((c) => c.catID).toList(), equals(afterIDs));
    });
  });
}