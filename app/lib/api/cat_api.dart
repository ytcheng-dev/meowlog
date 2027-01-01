import './errors/api_error_code.dart';
import './errors/api_exception.dart';
import './util/guard.dart';
import './util/check_util.dart';

import '../entity/cat_entity.dart';
import '../models/cat.dart';

export './errors/api_exception.dart' show ApiException;
export './errors/api_error_code.dart' show ApiErrorCode, CommonErrorCode, CatErrorCode;

class CatApi {
  CatApi(this._catEntity);

  final CatEntity _catEntity;

  Future<int> create({required String name, DateTime? birthDate}) {
    return guardApiCall(() => _create(name: name, birthDate: birthDate));
  }

  Future<void> update(int catID, {String? name, DateTime? birthDate, bool clearBirthDate = false}) {
    return guardApiCall(() => _update(catID, name: name, birthDate: birthDate, clearBirthDate: clearBirthDate));
  }

  Future<void> setArchived(int catID, {required bool isArchived}) {
    return guardApiCall(() => _setArchived(catID, isArchived: isArchived));
  }

  Future<void> delete(int catID) {
    return guardApiCall(() => _delete(catID));
  }

  Future<Cat> view(int catID) {
    return guardApiCall(() => _view(catID));
  }

  Stream<Cat> watchView(int catID) {
    return guardApiStream(() => _watchView(catID));
  }

  Stream<List<Cat>> watchList({bool? isArchived}) {
    return guardApiStream(() => _watchList(isArchived: isArchived));
  }

  Future<int> _create({required String name, DateTime? birthDate}) async {
    // checkIn
    final trimmedName = trimNotEmpty(name, CatErrorCode.invalidName);
    
    // checkArguments

    // checkPermission

    // run
    return await _catEntity.create(name: trimmedName, birthDate: birthDate);
  }

  Future<void> _update(int catID, {String? name, DateTime? birthDate, bool clearBirthDate = false}) async {
    // checkIn
    checkID(catID, CatErrorCode.invalidID);

    final String? trimmedName = name == null ? null : trimNotEmpty(name, CatErrorCode.invalidName);

    // checkArguments
    if (birthDate != null && clearBirthDate) {
      throw const ApiException(CatErrorCode.birthDateConflict);
    }
    if (name == null && birthDate == null && !clearBirthDate) {
      throw const ApiException(CommonErrorCode.noFieldToUpdate);
    }

    // checkPermission
    await _requireCat(catID);

    // run
    await _catEntity.update(catID, name: trimmedName, birthDate: birthDate, clearBirthDate: clearBirthDate);
  }

  Future<void> _setArchived(int catID, {required bool isArchived}) async {
    // checkIn
    checkID(catID, CatErrorCode.invalidID);

    // checkArguments

    // checkPermission
    final Cat cat = await _requireCat(catID);

    if (isArchived && cat.isArchived) {
      throw const ApiException(CatErrorCode.alreadyArchived);
    }
    else if (!isArchived && !cat.isArchived) {
      throw const ApiException(CatErrorCode.notArchived);
    }
    
    // run
    await _catEntity.update(catID, isArchived: isArchived);
  }

  Future<void> _delete(int catID) async {
    // checkIn
    checkID(catID, CatErrorCode.invalidID);

    // checkArguments

    // checkPermission
    await _requireCat(catID);

    // run
    await _catEntity.delete(catID);
  }

  Future<Cat> _view(int catID) async {
    // checkIn
    checkID(catID, CatErrorCode.invalidID);

    // checkArguments

    // checkPermission
    final Cat cat = await _requireCat(catID);

    // run
    return cat;
  }

  Stream<Cat> _watchView(int catID) async* {
    // checkIn
    checkID(catID, CatErrorCode.invalidID);

    // checkArguments

    await for (final Cat? cat in _catEntity.watchQuery(catID)) {
      // checkPermission
      if (cat == null) {
        throw const ApiException(CatErrorCode.invalidID);
      }

      // run
      yield cat;
    }
  }

  Stream<List<Cat>> _watchList({bool? isArchived}) async* {
    // checkIn
    // checkArguments
    // checkPermission
    
    // run
    yield* _catEntity.watchList(isArchived: isArchived);
  }

  // 使用：final Cat cat = await _requireCat(catID);
  Future<Cat> _requireCat(int catID) async {
    final Cat? cat = await _catEntity.query(catID);
    if (cat == null) throw const ApiException(CatErrorCode.invalidID);
    return cat;
  }
}