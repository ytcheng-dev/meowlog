import './errors/api_error_code.dart';
import './errors/api_exception.dart';
import './util/guard.dart';
import './util/check_util.dart';

import '../constants/symptom_type.dart';
import '../entity/cat_entity.dart';
import '../entity/symptom_record_entity.dart';
import '../models/cat.dart';

export './errors/api_exception.dart' show ApiException;
export './errors/api_error_code.dart' show ApiErrorCode, CommonErrorCode, SymptomRecordErrorCode;

class SymptomRecordApi {
  SymptomRecordApi(this._symptomRecordEntity, this._catEntity);

  final SymptomRecordEntity _symptomRecordEntity;
  final CatEntity _catEntity;

  Future<int> create({required int catID, required DateTime eventDate, required SymptomType symptomType, String? note}) {
    return guardApiCall(() => _create(catID: catID, eventDate: eventDate, symptomType: symptomType, note: note));
  }

  Future<int> _create({required int catID, required DateTime eventDate, required SymptomType symptomType, String? note}) async {
    // checkIn
    checkID(catID, SymptomRecordErrorCode.invalidCatID);
    checkDateNotFuture(eventDate, SymptomRecordErrorCode.invalidEventDate);

    // checkArguments

    // checkPermission
    final Cat cat = await _requireCat(catID);

    if (cat.isArchived) {
      throw const ApiException(SymptomRecordErrorCode.catAlreadyArchived);
    }

    // run
    return await _symptomRecordEntity.create(catID: catID, eventDate: eventDate, symptomType: symptomType, note: _trimOrNull(note));
  }

  // 選填的文字：去掉前後空白，空字串轉成 null
  String? _trimOrNull(String? value) {
    final String? trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  // 使用：final Cat cat = await _requireCat(catID);
  Future<Cat> _requireCat(int catID) async {
    final Cat? cat = await _catEntity.query(catID);
    if (cat == null) throw const ApiException(SymptomRecordErrorCode.invalidCatID);
    return cat;
  }
}
