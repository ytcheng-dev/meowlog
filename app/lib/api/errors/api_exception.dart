import 'api_error_code.dart';

class ApiException implements Exception {
  const ApiException(this.code, {this.detail});
  
  final ApiErrorCode code;
  final String? detail;

  @override
  String toString() {
    String msg = 'ApiException($code) ${code.message}';

    if (detail != null) {
      msg += ' ($detail)';
    }

    return msg;
  }
}