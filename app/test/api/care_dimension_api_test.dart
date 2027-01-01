import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/care_dimension_helper.dart';
import '../helper/care_dimension_option_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/care_dimension_entity.dart';
import 'package:meowlog/entity/care_dimension_option_entity.dart';

import 'package:meowlog/api/care_dimension_api.dart';

import 'package:meowlog/constants/care_category.dart';
import 'package:meowlog/constants/care_dimension_code.dart';
import 'package:meowlog/models/care_dimension.dart';
import 'package:meowlog/models/care_dimension_option.dart';

void main() {
  group('api/care_dimension_api', () {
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

    testList(getDB);
    testListOptions(getDB);
  });
}

CareDimensionApi createCareDimensionApi(AppDatabase db) {
  return CareDimensionApi(CareDimensionEntity(db), CareDimensionOptionEntity(db));
}

void testList(AppDatabase Function() getDB) {
  group('list', () {
    test('pageSize = 0', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);

      await expectLater(
        () => api.list(pageSize: 0),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.invalidPagination))
      );
    });

    test('pageNo = 0', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);

      await expectLater(
        () => api.list(pageNo: 0, pageSize: 2),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.invalidPagination))
      );
    });

    test('有 pageNo 沒有 pageSize', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);

      await expectLater(
        () => api.list(pageNo: 1),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.invalidPagination))
      );
    });

    test('沒有條件', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await api.list();

      CareDimensionHelper.expectCareDimensions(results, ids, [0, 1, 2, 3, 4, 5]);
    });

    test('category', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await api.list(category: CareCategory.feed);

      CareDimensionHelper.expectCareDimensions(results, ids, [0, 2, 5]);
    });

    test('code', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      // code1 出現在 feed 與 excretion 兩個類別
      final List<CareDimension> results = await api.list(code: 'code1');

      CareDimensionHelper.expectCareDimensions(results, ids, [0, 1]);
    });

    test('category 與 code', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await api.list(category: CareCategory.excretion, code: 'code1');

      CareDimensionHelper.expectCareDimensions(results, ids, [1]);
    });

    test('沒有符合的面向', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await api.list(category: CareCategory.water, code: 'code1');

      expect(results, isEmpty);
    });

    test('只給 pageSize', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await api.list(pageSize: 2);

      CareDimensionHelper.expectCareDimensions(results, ids, [0, 1]);
    });

    test('pageNo 與 pageSize', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final List<int> ids = await CareDimensionHelper.setDefaultData(db);

      final List<CareDimension> results = await api.list(pageNo: 2, pageSize: 2);

      CareDimensionHelper.expectCareDimensions(results, ids, [2, 3]);
    });

    test('內建資料以 CareDimensionCode 找到一筆', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);

      // 不呼叫 setDefaultData，使用建立資料庫時寫入的內建面向
      final List<CareDimension> results = await api.list(category: CareCategory.feed, code: CareDimensionCode.feedAcceptance);

      expect(results.length, equals(1));
      CareDimensionHelper.expectACareDimension(results.single, category: CareCategory.feed, code: CareDimensionCode.feedAcceptance);
    });
  });
}

void testListOptions(AppDatabase Function() getDB) {
  group('listOptions', () {
    test('careDimID <= 0', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);

      await expectLater(
        () => api.listOptions(0),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CareDimensionErrorCode.invalidID))
      );
    });

    test('careDimID 不存在', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);

      await expectLater(
        () => api.listOptions(123444),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CareDimensionErrorCode.invalidID))
      );
    });

    test('pageSize = 0', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      await expectLater(
        () => api.listOptions(data.careDimIDs[0], pageSize: 0),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.invalidPagination))
      );
    });

    test('pageNo = 0', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      await expectLater(
        () => api.listOptions(data.careDimIDs[0], pageNo: 0, pageSize: 2),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.invalidPagination))
      );
    });

    test('有 pageNo 沒有 pageSize', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      await expectLater(
        () => api.listOptions(data.careDimIDs[0], pageNo: 1),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.invalidPagination))
      );
    });

    test('依 sortOrder、careDimOptID 排序', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      // 面向 0：sortOrder = 1 有 3、5 兩筆，依 careDimOptID 排
      final List<CareDimensionOption> results = await api.listOptions(data.careDimIDs[0]);

      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, [2, 3, 5, 0]);
    });

    test('只列這個面向的選項', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await api.listOptions(data.careDimIDs[1]);

      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, [4, 1, 6]);
    });

    test('沒有選項的面向', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await api.listOptions(data.careDimIDs[2]);

      expect(results, isEmpty);
    });

    test('只給 pageSize', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await api.listOptions(data.careDimIDs[0], pageSize: 2);

      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, [2, 3]);
    });

    test('pageNo 與 pageSize', () async {
      final AppDatabase db = getDB();
      final CareDimensionApi api = createCareDimensionApi(db);
      final CareDimensionOptionDefaultIDs data = await CareDimensionOptionHelper.setDefaultData(db);

      final List<CareDimensionOption> results = await api.listOptions(data.careDimIDs[0], pageNo: 2, pageSize: 2);

      CareDimensionOptionHelper.expectCareDimensionOptions(results, data, [5, 0]);
    });
  });
}
