import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/cat.dart';

typedef CatSeed = ({String name, bool isArchived});

abstract final class CatHelper {
  static const List<CatSeed> defaultCats = [
      (name: 'name1', isArchived: true),
      (name: 'name2', isArchived: false),
      (name: 'name3', isArchived: true),
      (name: 'name4', isArchived: false),
      (name: 'name5', isArchived: true),
      (name: 'name6', isArchived: false),
      (name: 'name7', isArchived: true),
      (name: 'name8', isArchived: false),
      (name: 'name9', isArchived: true),
      (name: 'name10', isArchived: false),
    ];
    
  static Future<Cat?> queryCat(AppDatabase db, int catID) {
    return (db.select(db.cats)..where((row) => row.catID.equals(catID))).getSingleOrNull();
  }

  static Future<int> insertCat(AppDatabase db, {required String name, DateTime? birthDate, bool? isArchived}) {
    CatsCompanion data = CatsCompanion.insert(
                              name: name, 
                              birthDate: Value.absentIfNull(birthDate), 
                              isArchived: Value.absentIfNull(isArchived)
                            );

    return db.into(db.cats).insert(data);
  }

  static Future<void> updateCat(AppDatabase db, int catID, {String? name, bool? isArchived, DateTime? birthDate}) {
    CatsCompanion data = CatsCompanion(
                              name: Value.absentIfNull(name), 
                              birthDate: Value.absentIfNull(birthDate), 
                              isArchived: Value.absentIfNull(isArchived)
                            );

    return (db.update(db.cats)..where((row) => row.catID.equals(catID))).write(data);
  }

  static Future<void> deleteCat(AppDatabase db, int catID) {
    return (db.delete(db.cats)..where((row) => row.catID.equals(catID))).go();
  }

  static Future<List<int>> setDefaultData(AppDatabase db) async {
    List<int> ids = [];

    for (final CatSeed data in defaultCats) {
      int id = await insertCat(db, name: data.name, isArchived: data.isArchived);
      ids.add(id);
    }

    return ids;
  }

  static void expectACat(Cat? res, {int? catID, String? name, bool? isArchived, DateTime? birthDate, bool? nullBirthDate}) {
    expect(res, isNotNull);

    if (res != null) {
      if (catID != null) {
        expect(res.catID, equals(catID));
      }

      if (name != null) {
        expect(res.name, equals(name));
      }

      if (isArchived != null) {
        expect(res.isArchived, equals(isArchived));
      }

      if (birthDate != null) {
        expect(res.birthDate, equals(birthDate));
      }
      else if (nullBirthDate != null && nullBirthDate) {
        expect(res.birthDate, isNull);
      }
    }
  }

  static void expectCats(List<Cat> results, List<int> ids, List<int> expectedIndexes) {
    expect(results.length, equals(expectedIndexes.length));

    for (final (index, res) in results.indexed) {
      final int targetIdx = expectedIndexes[index];
      final CatSeed target = defaultCats[targetIdx];

      CatHelper.expectACat(res, catID: ids[targetIdx], name: target.name, isArchived: target.isArchived);
    }
  }
}

