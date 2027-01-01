import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:clock/clock.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/googleapis_auth.dart';

import '../../interfaces/account_auth.dart';
import '../../interfaces/backup_storage.dart';

import 'google_oauth_config.dart';

// 備份檔儲存的 Google Drive 實作（介面：interfaces/backup_storage.dart）
// 備份檔放在 appDataFolder，以 fileName 識別；查到多份同名檔案時，使用修改時間最新的一份
// App 中只透過 backupStorageProvider 建立這個類別
class GoogleDriveBackupStorage implements BackupStorage {
  GoogleDriveBackupStorage({
    required this._accountAuth,
    required this._httpClient,
    required this._fileName,
  });

  static const _keyFormatVersion = 'formatVersion';
  static const _keySchemaVersion = 'schemaVersion';
  static const _keyBackupID = 'backupID';
  static const _keyUploadedAt = 'uploadedAt';
  static const _keyCatCount = 'catCount';

  final AccountAuth _accountAuth;
  final http.Client _httpClient;
  final String _fileName;

  @override
  Future<BackupProperties?> find({required String email}) {
    return _runDriveApi(email, (drive.DriveApi api) async {
      final drive.File? file = await _findFile(api);

      if (file == null) {
        return null;
      }

      return _getBackupProperties(file);
    });
  }

  @override
  Future<void> upload({required String email, required File file, required BackupProperties properties}) {
    return _runDriveApi(email, (drive.DriveApi api) async {
      final drive.File? existFile = await _findFile(api);

      final Map<String, String> appProps = _getAppProperties(properties);
      final drive.Media media = drive.Media(file.openRead(), await file.length());

      if (existFile == null) {
        await api.files.create(
          drive.File(
            appProperties: appProps,
            name: _fileName,
            mimeType: 'application/octet-stream',
            parents: ['appDataFolder']
          ), 
          uploadMedia: media);
      }
      else {
        await api.files.update(drive.File(appProperties: appProps), existFile.id!, uploadMedia: media);
      }
    });
  }

  @override
  Future<void> download({required String email, required File destination}) {
    return _runDriveApi(email, (drive.DriveApi api) async {
      final drive.File? existFile = await _findFile(api);

      if (existFile == null) {
        throw BackupStorageException(BackupStorageErrorCode.failed, detail: '雲端沒有備份');
      }

      final drive.Media media = await api.files.get(existFile.id!, downloadOptions: drive.DownloadOptions.fullMedia) as drive.Media;

      final IOSink sink = destination.openWrite();
      try{
        await sink.addStream(media.stream);
      }
      finally {
        await sink.close();
      }
      
    });
  }

  
  Future<drive.File?> _findFile(drive.DriveApi api) async {
    final drive.FileList fileList = await api.files.list(spaces: 'appDataFolder', q: "name = '$_fileName'", orderBy: 'modifiedTime desc', $fields: 'files(id, appProperties)');
    final files = fileList.files ?? []; 

    if (files.length > 1) {
      if (kDebugMode) {
        debugPrint('找到 ${files.length} 份同名備份檔：${files.map((f) => f.id).join(', ')}');
      }

      return files[0];
    }
    else if (files.length == 1) {
      return files[0];
    }
    else {
      return null;
    }
  }

  BackupProperties _getBackupProperties(drive.File file) {
    final Map<String, String?>? prop = file.appProperties;

    if (prop == null) {
      throw BackupStorageException(BackupStorageErrorCode.failed, detail: '備份檔無屬性資料記錄');
    }

    return BackupProperties(
      formatVersion: _readPropInt(prop, _keyFormatVersion),
      schemaVersion: _readPropInt(prop, _keySchemaVersion),
      backupID: _readPropString(prop, _keyBackupID ),
      uploadedAt: _readPropDateTime(prop, _keyUploadedAt ),
      catCount: _readPropInt(prop, _keyCatCount)
    );
  }

  Map<String, String> _getAppProperties(BackupProperties properties) {
    return {
      _keyFormatVersion: properties.formatVersion.toString(),
      _keySchemaVersion: properties.schemaVersion.toString(),
      _keyBackupID: properties.backupID,
      _keyUploadedAt: properties.uploadedAt.toUtc().toIso8601String(),
      _keyCatCount: properties.catCount.toString()
    };
  }

  int _readPropInt(Map<String, String?> props, String key) {
    final String? value = props[key];
    if (value == null) {
      throw BackupStorageException(BackupStorageErrorCode.failed, detail: '備份檔屬性缺少 $key');
    }

    final int? parsed = int.tryParse(value);
    if (parsed == null) {
      throw BackupStorageException(BackupStorageErrorCode.failed, detail: '備份檔屬性 $key 的格式不對：$value');
    }

    return parsed;
  }

  String _readPropString(Map<String, String?> props, String key) {
    final String? value = props[key];
    if (value == null || value == '') {
      throw BackupStorageException(BackupStorageErrorCode.failed, detail: '備份檔屬性缺少 $key');
    }

    return value;
  }

  DateTime _readPropDateTime(Map<String, String?> props, String key) {
    final String? value = props[key];
    if (value == null) {
      throw BackupStorageException(BackupStorageErrorCode.failed, detail: '備份檔屬性缺少 $key');
    }

    final DateTime? parsed = DateTime.tryParse(value);
    if (parsed == null || !parsed.isUtc) {
      throw BackupStorageException(BackupStorageErrorCode.failed, detail: '備份檔屬性 $key 的格式不對：$value');
    }

    return parsed.toUtc();
  }

  BackupStorageException _handleError(Object e) {
    if (kDebugMode) {
      debugPrint(e.toString());
    }

    if (e is BackupStorageException) {
      return e;
    }
    else if (e is AccountAuthException) {
      BackupStorageErrorCode code;

      switch(e.code) {
        case AccountAuthErrorCode.reauthRequired:
          code = BackupStorageErrorCode.reauthRequired;
        break;
        case AccountAuthErrorCode.canceled:
          code = BackupStorageErrorCode.failed;
        break;
        case AccountAuthErrorCode.failed:
          code = BackupStorageErrorCode.failed;
        break;
      }

      return BackupStorageException(code, detail: e.detail);
    }
    else if (e is http.ClientException) {
      return BackupStorageException(BackupStorageErrorCode.network, detail: e.toString());
    }
    else if (e is SocketException) {
      return BackupStorageException(BackupStorageErrorCode.network, detail: e.toString());
    }
    else {
      return BackupStorageException(BackupStorageErrorCode.failed, detail: e.toString());
    }
  }

  Future<T> _runDriveApi<T>(String email, Future<T> Function(drive.DriveApi api) action) async {
    final String token;
    try {
      token = await _accountAuth.getDriveAccessToken(email: email);
    }
    catch (e) {
      throw _handleError(e);   // AccountAuthException 的轉換
    }
    
    final AccessToken accessToken = AccessToken('Bearer', token, clock.now().toUtc().add(const Duration(hours: 1)));
    final AccessCredentials cred = AccessCredentials(accessToken, null, googleDriveScopes);
    final AuthClient authClient = authenticatedClient(_httpClient, cred);
    final api = drive.DriveApi(authClient);

    try{
      return await action(api);
    }
    catch(e) {
      if (e is AccessDeniedException || (e is drive.DetailedApiRequestError && e.status == 401)) {
        if (kDebugMode) {
          debugPrint(e.toString());
        }

        try{
          await _accountAuth.clearDriveAccessToken(accessToken: token);
        }
        catch(clearError) {
          // 清 token 失敗不能蓋掉原本的錯誤，忽略
        }

        throw BackupStorageException(BackupStorageErrorCode.reauthRequired, detail: e.toString());
      }

      throw _handleError(e); 
    }
    finally {
      authClient.close();
    }
  }
}
