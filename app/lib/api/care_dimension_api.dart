import './errors/api_error_code.dart';
import './errors/api_exception.dart';
import './util/guard.dart';
import './util/check_util.dart';

import '../constants/care_category.dart';
import '../entity/care_dimension_entity.dart';
import '../entity/care_dimension_option_entity.dart';
import '../models/care_dimension.dart';
import '../models/care_dimension_option.dart';

export './errors/api_exception.dart' show ApiException;
export './errors/api_error_code.dart' show ApiErrorCode, CommonErrorCode, CareDimensionErrorCode;

class CareDimensionApi {
  CareDimensionApi(this._careDimensionEntity, this._careDimensionOptionEntity);

  final CareDimensionEntity _careDimensionEntity;
  final CareDimensionOptionEntity _careDimensionOptionEntity;

  Future<List<CareDimension>> list({CareCategory? category, String? code, int? pageNo, int? pageSize}) {
    return guardApiCall(() => _list(category: category, code: code, pageNo: pageNo, pageSize: pageSize));
  }

  Future<List<CareDimensionOption>> listOptions(int careDimID, {int? pageNo, int? pageSize}) {
    return guardApiCall(() => _listOptions(careDimID, pageNo: pageNo, pageSize: pageSize));
  }

  Future<List<CareDimension>> _list({CareCategory? category, String? code, int? pageNo, int? pageSize}) async {
    // checkIn

    // checkArguments
    checkPagination(pageNo, pageSize);

    // checkPermission

    // run
    return await _careDimensionEntity.list(category: category, code: code, pageNo: pageNo, pageSize: pageSize);
  }

  Future<List<CareDimensionOption>> _listOptions(int careDimID, {int? pageNo, int? pageSize}) async {
    // checkIn
    checkID(careDimID, CareDimensionErrorCode.invalidID);

    // checkArguments
    checkPagination(pageNo, pageSize);

    // checkPermission
    await _requireCareDimension(careDimID);

    // run
    return await _careDimensionOptionEntity.list(careDimID: careDimID, pageNo: pageNo, pageSize: pageSize);
  }

  // 使用：await _requireCareDimension(careDimID);
  Future<CareDimension> _requireCareDimension(int careDimID) async {
    final CareDimension? careDimension = await _careDimensionEntity.query(careDimID);
    if (careDimension == null) throw const ApiException(CareDimensionErrorCode.invalidID);
    return careDimension;
  }
}
