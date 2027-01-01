import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';
import 'package:meowlog/db/seeds/care_dimension_seeds.dart';
import 'package:meowlog/db/care_dimensions.dart';
import 'package:meowlog/db/care_dimension_options.dart';

import 'package:meowlog/constants/care_category.dart';

void main() {
    group('db/seeds/care_dimension_seeds', () {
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

        testCareDimensionSeed(getDB);
    });
}

// 定案內容（docs/design/資料結構初稿.md「內建資料」）
const List<({CareCategory category, String code, String label, List<String> options})> expectedSeeds = [
    (category: CareCategory.feed, code: 'acceptance', label: '接受度', options: ['超級不愛', '不愛', '普通', '喜歡']),
    (category: CareCategory.feed, code: 'granule_size', label: '飼料顆粒大小', options: ['大', '中', '小']),
    (category: CareCategory.excretion, code: 'stool_granule_size', label: '排便顆粒大小', options: ['大', '中', '小']),
    (category: CareCategory.excretion, code: 'stool_texture', label: '排便性狀', options: ['正常', '軟便', '拉稀']),
    (category: CareCategory.excretion, code: 'urine_condition', label: '尿液狀況', options: ['正常', '血尿', '其他異常']),
    (category: CareCategory.water, code: 'level', label: '飲水程度', options: ['變多', '正常', '變少'])
];

void testCareDimensionSeed(AppDatabase Function() getDB) {
    group('CareDimensionSeed', () {
        // B：驗證資料檔內容
        test('seed data: count', () {
            expect(careDimensionSeeds.length, equals(expectedSeeds.length));
        });

        for (final expected in expectedSeeds) {
            test('seed data: ${expected.category.name}/${expected.code}', () {
                final matches = careDimensionSeeds.where((r) => r.code == expected.code && r.category == expected.category).toList();
                expect(matches.length, equals(1), reason: '${expected.category.name}/${expected.code} 應在資料檔中恰好出現一次');

                final CareDimensionSeed seed = matches.single;

                expect(seed.category, equals(expected.category));
                expect(seed.code, equals(expected.code));
                expect(seed.label, equals(expected.label));
                expect(seed.options, equals(expected.options));
            });
        }

        // A：驗證寫入機制
        test('DB init data: count', () async {
            AppDatabase db = getDB();

            final careDimensions = await db.select(db.careDimensions).get();
            expect(careDimensions.length, equals(careDimensionSeeds.length));

            final options = await db.select(db.careDimensionOptions).get();
            final seedOptionCount = careDimensionSeeds.fold<int>(0, (sum, seed) => sum + seed.options.length);
            expect(options.length, equals(seedOptionCount));
        });

        for (final seed in careDimensionSeeds) {
            test('DB init data: ${seed.category.name}/${seed.code}', () async {
                AppDatabase db = getDB();

                final code = seed.code,
                      category = seed.category;

                CareDimension careDimension = await (db.select(db.careDimensions)..where((row) => row.code.equals(code) & row.category.equalsValue(category))).getSingle();

                expect(careDimension.category, equals(seed.category));
                expect(careDimension.code, equals(seed.code));
                expect(careDimension.label, equals(seed.label));

                List<CareDimensionOption> options = await (db.select(db.careDimensionOptions)
                                                            ..where((row) => row.careDimID.equals(careDimension.careDimID))
                                                            ..orderBy([
                                                                (row) => OrderingTerm.asc(row.sortOrder)
                                                            ])).get();

                expect(options.length, equals(seed.options.length));

                for (int index = 0; index < seed.options.length; index++) {
                    final seedOptText = seed.options[index],
                          opt = options[index];

                    expect(opt.optText, equals(seedOptText));
                    expect(opt.sortOrder, equals(index));
                }
            });
        }
    });
}
