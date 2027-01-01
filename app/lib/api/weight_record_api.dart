import './errors/api_error_code.dart';
import './errors/api_exception.dart';
import './util/guard.dart';
import './util/check_util.dart';

import '../constants/weight_limit.dart';
import '../entity/cat_entity.dart';
import '../entity/weight_record_entity.dart';
import '../models/cat.dart';

export './errors/api_exception.dart' show ApiException;
export './errors/api_error_code.dart' show ApiErrorCode, CommonErrorCode, WeightRecordErrorCode;

class WeightRecordApi {
  WeightRecordApi(this._weightRecordEntity, this._catEntity);

  final WeightRecordEntity _weightRecordEntity;
  final CatEntity _catEntity;

  Future<int> create({required int catID, required DateTime eventDate, required int weightInGrams}) {
    return guardApiCall(() => _create(catID: catID, eventDate: eventDate, weightInGrams: weightInGrams));
  }

  Future<int> _create({required int catID, required DateTime eventDate, required int weightInGrams}) async {
    // checkIn
    checkID(catID, WeightRecordErrorCode.invalidCatID);
    checkDateNotFuture(eventDate, WeightRecordErrorCode.invalidEventDate);

    if (weightInGrams <= 0 || weightInGrams > WeightLimit.maxWeightInGrams) {
      throw const ApiException(WeightRecordErrorCode.invalidWeightInGrams);
    }

    // checkArguments

    // checkPermission
    final Cat cat = await _requireCat(catID);

    if (cat.isArchived) {
      throw const ApiException(WeightRecordErrorCode.catAlreadyArchived);
    }

    // run
    return await _weightRecordEntity.create(catID: catID, eventDate: eventDate, weightInGrams: weightInGrams);
  }

  // 使用：final Cat cat = await _requireCat(catID);
  Future<Cat> _requireCat(int catID) async {
    final Cat? cat = await _catEntity.query(catID);
    if (cat == null) throw const ApiException(WeightRecordErrorCode.invalidCatID);
    return cat;
  }
}
