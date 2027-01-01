import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/database_info_entity.dart';

void main() {
  group('entity/database_info_entity', () {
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

    testSchemaVersion(getDB);
  });
}

void testSchemaVersion(AppDatabase Function() getDB) {
  group('schemaVersion', () {
    // 預期值直接寫出來；schema 版本升級時這裡要跟著改，順便檢查同步 api 的版本判斷
    test('回傳 App 的 schema 版本 1', () {
      final DatabaseInfoEntity entity = DatabaseInfoEntity(getDB());

      expect(entity.schemaVersion, 1);
    });
  });
}
