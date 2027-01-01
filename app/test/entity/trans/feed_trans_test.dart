import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_feed_entity.dart';
import '../../helper/feed_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/feed_entity.dart';
import 'package:meowlog/entity/trans/feed_trans.dart';

void main() {
  group('entity/trans/feed_trans', () {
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

    testEndFeeds(getDB);
  });
}

void testEndFeeds(AppDatabase Function() getDB) {
  group('endFeeds', () {
    final DateTime endDate = DateTime.parse('2026-09-30');

    test('全部成功', () async {
      final AppDatabase db = getDB();
      final FeedTrans trans = FeedTrans(db, FeedEntity(db));

      final List<int> ids = await FeedHelper.setDefaultData(db);

      // 第 0 筆原本就有 endDate（05-31），第 2、6 筆是 null
      await trans.endFeeds([ids[0], ids[2], ids[6]], endDate: endDate);

      // 指定的飼料：endDate 變成參數 endDate，其他欄位不變
      for (final int i in [0, 2, 6]) {
        final FeedSeed seed = FeedHelper.defaultFeeds[i];
        FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, ids[i]),
          foodName: seed.foodName,
          startDate: FeedHelper.toDate(seed.startDate), nullStartDate: seed.startDate == null,
          endDate: endDate
        );
      }

      // 沒有指定的飼料：endDate 和預設資料相同
      for (final int i in [1, 3, 4, 5, 7]) {
        final FeedSeed seed = FeedHelper.defaultFeeds[i];
        FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, ids[i]),
          endDate: FeedHelper.toDate(seed.endDate), nullEndDate: seed.endDate == null
        );
      }
    });

    test('有不存在的 id 時，不拋出例外，其他飼料照常寫入', () async {
      final AppDatabase db = getDB();
      final FeedTrans trans = FeedTrans(db, FeedEntity(db));

      final List<int> ids = await FeedHelper.setDefaultData(db);

      // 不存在的 id 放在中間，確認它後面的飼料也照常寫入
      await trans.endFeeds([ids[2], 99999, ids[6]], endDate: endDate);

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, ids[2]), endDate: endDate);
      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, ids[6]), endDate: endDate);
    });

    test('中途拋出例外時全部還原', () async {
      final AppDatabase db = getDB();
      final FakeFeedEntity entity = FakeFeedEntity(db, updateThrowAt: 2);
      final FeedTrans trans = FeedTrans(db, entity);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      // 第 1 次（第 0 筆）寫入，第 2 次（第 6 筆）拋出例外，第 3 次（第 2 筆）不會執行
      await expectLater(
        trans.endFeeds([ids[0], ids[6], ids[2]], endDate: endDate),
        throwsA(same(entity.updateError))
      );

      // 第 1 次呼叫確實寫入了一筆，避免「根本沒寫入」也讓測試通過
      expect(entity.updateCallCount, equals(2));
      expect(entity.updateCounts, equals([1]));

      // 第 0 筆的寫入被還原，維持原本的 endDate
      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, ids[0]), endDate: DateTime.parse('2026-05-31'));
      // 第 6、2 筆沒有被寫入
      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, ids[6]), nullEndDate: true);
      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, ids[2]), nullEndDate: true);
    });
  });
}
