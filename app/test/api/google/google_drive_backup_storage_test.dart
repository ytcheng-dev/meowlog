import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../fakes/fake_account_auth.dart';

import 'package:meowlog/interfaces/account_auth.dart';
import 'package:meowlog/interfaces/backup_storage.dart';

import 'package:meowlog/api/google/google_drive_backup_storage.dart';

const String _email = 'cat@example.com';
const String _fileName = 'test_backup.db';
const String _token = 'drive-token';

typedef _Handler = Future<http.Response> Function(http.Request request);

typedef _Fixture = ({
  GoogleDriveBackupStorage storage,
  FakeAccountAuth auth,
  List<http.Request> requests,
});

// 建立被測的 GoogleDriveBackupStorage 與注入的假實作；getDriveAccessToken 回傳 _token
// requests 依序記錄 MockClient 收到的每個請求；沒有指定 handler 時回傳空的檔案清單
_Fixture _create({_Handler? handler}) {
  final FakeAccountAuth auth = FakeAccountAuth()..getDriveAccessTokenResult = _token;
  final List<http.Request> requests = [];
  final _Handler respond = handler ?? (_) async => _filesResponse([]);
  final MockClient client = MockClient((http.Request request) {
    requests.add(request);
    return respond(request);
  });

  return (
    storage: GoogleDriveBackupStorage(accountAuth: auth, httpClient: client, fileName: _fileName),
    auth: auth,
    requests: requests,
  );
}

// JSON 回應；一定加上 content-type
http.Response _jsonResponse(Object body, {int status = 200, Map<String, String> headers = const {}}) {
  return http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8', ...headers});
}

// files.list 的回應
http.Response _filesResponse(List<Map<String, Object?>> files) {
  return _jsonResponse({'files': files});
}

// Drive 的錯誤回應：body 的 error.code 與 HTTP 狀態碼相同（DetailedApiRequestError 的 status 取自 body）
// wwwAuthenticate 為 true 時加上小寫的 www-authenticate header（googleapis_auth 看到它會拋 AccessDeniedException）
http.Response _errorResponse(int status, {bool wwwAuthenticate = false}) {
  return _jsonResponse(
    {'error': {'code': status, 'message': 'error message $status'}},
    status: status,
    headers: wwwAuthenticate ? {'www-authenticate': 'Bearer realm="https://accounts.google.com/", error="invalid_token"'} : const {},
  );
}

// 5 個屬性都正確的 appProperties；key 寫死成字串，實作的 key 拼錯時測試才會變紅
Map<String, String> _validProps({String backupID = 'backup-1'}) {
  return {
    'formatVersion': '1',
    'schemaVersion': '3',
    'backupID': backupID,
    'uploadedAt': '2026-10-18T01:45:00.000Z',
    'catCount': '2',
  };
}

// 回傳一筆檔案、屬性為 props 的 handler
_Handler _oneFile(Map<String, String> props) {
  return (_) async => _filesResponse([{'id': 'file-1', 'appProperties': props}]);
}

// 拋出 code 的 BackupStorageException；有指定 detail 時一併比對（可以是值或 Matcher）
Matcher _throwsStorage(BackupStorageErrorCode code, {Object? detail}) {
  return throwsA(isA<BackupStorageException>()
    .having((e) => e.code, 'code', code)
    .having((e) => e.detail, 'detail', detail ?? anything));
}

// 本機檔案的內容：0～255 每個位元組各一個；長度不是 3 的倍數，base64 需要補齊
final List<int> _content = List<int>.generate(256, (int i) => i);

// 對應 _validProps() 的 BackupProperties；uploadedAt 預設是 UTC
BackupProperties _properties({DateTime? uploadedAt}) {
  return BackupProperties(
    formatVersion: 1,
    schemaVersion: 3,
    backupID: 'backup-1',
    uploadedAt: uploadedAt ?? DateTime.utc(2026, 10, 18, 1, 45),
    catCount: 2,
  );
}

// 在暫存資料夾裡的本機檔案；測試結束時刪除整個資料夾
// bytes 是 null 時不建立檔案，只回傳路徑
Future<File> _localFile(List<int>? bytes) async {
  final Directory dir = await Directory.systemTemp.createTemp('meowlog_test_');
  addTearDown(() => dir.delete(recursive: true));

  final File file = File('${dir.path}${Platform.pathSeparator}local.db');
  if (bytes != null) {
    await file.writeAsBytes(bytes);
  }

  return file;
}

// 依請求的 method 與 path 分派回應：
//   GET /drive/v3/files：list（預設是空的檔案清單）
//   POST /upload/drive/v3/files、PATCH /upload/drive/v3/files/<id>：upload（預設回傳 id 是 file-1 的檔案）
//   GET /drive/v3/files/<id>：download（預設回傳 _content）
// 其他請求拋 StateError；實作會把它轉成 failed，所以每個測試都用 _paths 比對請求的順序
_Handler _route({_Handler? list, _Handler? upload, _Handler? download}) {
  return (http.Request request) async {
    final String method = request.method;
    final String path = request.url.path;

    if (method == 'GET' && path == '/drive/v3/files') {
      return (list ?? (_) async => _filesResponse([]))(request);
    }
    if ((method == 'POST' && path == '/upload/drive/v3/files') || (method == 'PATCH' && path.startsWith('/upload/drive/v3/files/'))) {
      return (upload ?? (_) async => _jsonResponse({'id': 'file-1'}))(request);
    }
    if (method == 'GET' && path.startsWith('/drive/v3/files/')) {
      return (download ?? (_) async => _mediaResponse(_content))(request);
    }

    throw StateError('沒有預期的請求：$method $path');
  };
}

// files.get（alt=media）的回應；googleapis 要求一定有 content-type
http.Response _mediaResponse(List<int> bytes) {
  return http.Response.bytes(bytes, 200, headers: {'content-type': 'application/octet-stream'});
}

// 請求依序轉成「method path」，用來比對送出了哪些請求
List<String> _paths(List<http.Request> requests) {
  return requests.map((http.Request r) => '${r.method} ${r.url.path}').toList();
}

typedef _Multipart = ({Map<String, Object?> metadata, String mediaHeaders, List<int> content});

// 解析 multipart/related 上傳請求的 body：第 1 段是 metadata（JSON），第 2 段是檔案內容（base64）
_Multipart _parseMultipart(http.Request request) {
  final String contentType = request.headers['content-type'] ?? '';
  final RegExpMatch? match = RegExp(r'boundary="?([^";]+)"?').firstMatch(contentType);
  if (match == null) {
    throw StateError('content-type 沒有 boundary：$contentType');
  }
  final String boundary = match.group(1)!;

  // 用 --boundary 切開：第 0 段是開頭前的空字串，最後一段是結尾的 --
  final List<String> parts = utf8.decode(request.bodyBytes).split('--$boundary');
  expect(parts.length, 4, reason: 'multipart 應該剛好有兩段');

  // 每一段的 header 與內容以空行分開
  ({String headers, String body}) splitPart(String part) {
    final int index = part.indexOf('\r\n\r\n');
    return (headers: part.substring(0, index).trim(), body: part.substring(index + 4).trim());
  }

  final ({String headers, String body}) meta = splitPart(parts[1]);
  final ({String headers, String body}) media = splitPart(parts[2]);

  return (
    metadata: jsonDecode(meta.body) as Map<String, Object?>,
    mediaHeaders: media.headers,
    content: base64Decode(media.body),
  );
}

void main() {
  group('api/google/google_drive_backup_storage', () {
    testCommon();
    testFind();
    testUpload();
    testDownload();
    testErrors();
  });
}

// 每個方法共通的流程：取得 token、AccountAuth 的錯誤轉換（以 find() 觸發）
void testCommon() {
  group('共通', () {
    test('用 email 呼叫 getDriveAccessToken()；請求帶 Authorization: Bearer <token>', () async {
      final _Fixture f = _create();

      await f.storage.find(email: _email);

      expect(f.auth.getDriveAccessTokenCalls, [_email]);
      expect(f.requests.single.headers['Authorization'], 'Bearer $_token');
    });

    test('getDriveAccessToken() 拋 reauthRequired：拋 reauthRequired，detail 沿用；不送出 HTTP 請求', () async {
      final _Fixture f = _create();
      f.auth.getDriveAccessTokenError = const AccountAuthException(AccountAuthErrorCode.reauthRequired, detail: '授權已失效');

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.reauthRequired, detail: '授權已失效'));
      expect(f.requests, isEmpty);
    });

    for (final AccountAuthErrorCode code in [AccountAuthErrorCode.failed, AccountAuthErrorCode.canceled]) {
      test('getDriveAccessToken() 拋 ${code.name}：拋 failed，detail 沿用；不送出 HTTP 請求', () async {
        final _Fixture f = _create();
        f.auth.getDriveAccessTokenError = AccountAuthException(code, detail: 'auth detail');

        await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.failed, detail: 'auth detail'));
        expect(f.requests, isEmpty);
      });
    }

    test('getDriveAccessToken() 拋非 AccountAuthException 的例外：拋 failed；不送出 HTTP 請求', () async {
      final _Fixture f = _create();
      f.auth.getDriveAccessTokenError = StateError('boom');

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.failed));
      expect(f.requests, isEmpty);
    });
  });
}

void testFind() {
  group('find', () {
    test('查詢條件：GET /drive/v3/files，spaces、q、orderBy、fields', () async {
      final _Fixture f = _create();

      await f.storage.find(email: _email);

      final http.Request request = f.requests.single;
      final Map<String, String> query = request.url.queryParameters;
      expect(request.method, 'GET');
      expect(request.url.path, '/drive/v3/files');
      expect(query['spaces'], 'appDataFolder');
      expect(query['q'], "name = '$_fileName'");
      expect(query['orderBy'], 'modifiedTime desc');
      expect(query['fields'], allOf(contains('id'), contains('appProperties')));
    });

    test('files 是空清單：回傳 null', () async {
      final _Fixture f = _create(handler: (_) async => _filesResponse([]));

      expect(await f.storage.find(email: _email), isNull);
    });

    test('回應沒有 files 欄位：回傳 null', () async {
      final _Fixture f = _create(handler: (_) async => _jsonResponse({}));

      expect(await f.storage.find(email: _email), isNull);
    });

    test('一筆、5 個屬性都正確：回傳每個欄位；uploadedAt 是 UTC', () async {
      final _Fixture f = _create(handler: _oneFile(_validProps()));

      final BackupProperties? props = await f.storage.find(email: _email);

      expect(props, isNotNull);
      expect(props!.formatVersion, 1);
      expect(props.schemaVersion, 3);
      expect(props.backupID, 'backup-1');
      expect(props.uploadedAt, DateTime.utc(2026, 10, 18, 1, 45));
      expect(props.uploadedAt.isUtc, isTrue);
      expect(props.catCount, 2);
    });

    test('兩筆：使用第一筆', () async {
      final _Fixture f = _create(handler: (_) async => _filesResponse([
        {'id': 'file-1', 'appProperties': _validProps(backupID: 'backup-1')},
        {'id': 'file-2', 'appProperties': _validProps(backupID: 'backup-2')},
      ]));

      final BackupProperties? props = await f.storage.find(email: _email);

      expect(props?.backupID, 'backup-1');
    });

    test('appProperties 不存在：拋 failed', () async {
      final _Fixture f = _create(handler: (_) async => _filesResponse([{'id': 'file-1'}]));

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.failed));
    });

    for (final String key in ['formatVersion', 'schemaVersion', 'backupID', 'uploadedAt', 'catCount']) {
      test('缺少 $key：拋 failed，detail 包含 $key', () async {
        final _Fixture f = _create(handler: _oneFile(_validProps()..remove(key)));

        await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.failed, detail: contains(key)));
      });
    }

    for (final String key in ['formatVersion', 'schemaVersion', 'catCount']) {
      test('$key 不是整數（abc）：拋 failed，detail 包含 $key', () async {
        final _Fixture f = _create(handler: _oneFile(_validProps()..[key] = 'abc'));

        await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.failed, detail: contains(key)));
      });
    }

    test('uploadedAt 格式不對（not-a-date）：拋 failed，detail 包含 uploadedAt', () async {
      final _Fixture f = _create(handler: _oneFile(_validProps()..['uploadedAt'] = 'not-a-date'));

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.failed, detail: contains('uploadedAt')));
    });

    test('uploadedAt 帶時區偏移（+08:00）：回傳同一時刻的 UTC', () async {
      final _Fixture f = _create(handler: _oneFile(_validProps()..['uploadedAt'] = '2026-10-18T09:45:00.000+08:00'));

      final BackupProperties? props = await f.storage.find(email: _email);

      expect(props?.uploadedAt, DateTime.utc(2026, 10, 18, 1, 45));
      expect(props?.uploadedAt.isUtc, isTrue);
    });

    test('uploadedAt 沒有時區：拋 failed，detail 包含 uploadedAt', () async {
      final _Fixture f = _create(handler: _oneFile(_validProps()..['uploadedAt'] = '2026-10-18T01:45:00.000'));

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.failed, detail: contains('uploadedAt')));
    });

    test('backupID 是空字串：拋 failed，detail 包含 backupID', () async {
      final _Fixture f = _create(handler: _oneFile(_validProps(backupID: '')));

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.failed, detail: contains('backupID')));
    });
  });
}

// Drive 請求失敗時的錯誤轉換（以 find() 觸發）
void testErrors() {
  group('錯誤', () {
    test('401 帶 www-authenticate：用同一個 token 呼叫 clearDriveAccessToken()，拋 reauthRequired；不重試', () async {
      final _Fixture f = _create(handler: (_) async => _errorResponse(401, wwwAuthenticate: true));

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.reauthRequired));
      expect(f.auth.clearDriveAccessTokenCalls, [_token]);
      expect(f.requests.length, 1);
    });

    test('401 不帶 www-authenticate：用同一個 token 呼叫 clearDriveAccessToken()，拋 reauthRequired；不重試', () async {
      final _Fixture f = _create(handler: (_) async => _errorResponse(401));

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.reauthRequired));
      expect(f.auth.clearDriveAccessTokenCalls, [_token]);
      expect(f.requests.length, 1);
    });

    test('403 帶 www-authenticate：用同一個 token 呼叫 clearDriveAccessToken()，拋 reauthRequired', () async {
      final _Fixture f = _create(handler: (_) async => _errorResponse(403, wwwAuthenticate: true));

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.reauthRequired));
      expect(f.auth.clearDriveAccessTokenCalls, [_token]);
    });

    test('token 被拒絕而且 clearDriveAccessToken() 也失敗：仍拋 reauthRequired', () async {
      final _Fixture f = _create(handler: (_) async => _errorResponse(401, wwwAuthenticate: true));
      f.auth.clearDriveAccessTokenError = const AccountAuthException(AccountAuthErrorCode.failed);

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.reauthRequired));
      expect(f.auth.clearDriveAccessTokenCalls, [_token]);
    });

    for (final int status in [403, 404, 500]) {
      test('$status：拋 failed，detail 包含 $status；不呼叫 clearDriveAccessToken()', () async {
        final _Fixture f = _create(handler: (_) async => _errorResponse(status));

        await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.failed, detail: contains('$status')));
        expect(f.auth.clearDriveAccessTokenCalls, isEmpty);
      });
    }

    test('MockClient 拋 http.ClientException：拋 network；不呼叫 clearDriveAccessToken()', () async {
      final _Fixture f = _create(handler: (_) async => throw http.ClientException('connection failed'));

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.network));
      expect(f.auth.clearDriveAccessTokenCalls, isEmpty);
    });

    test('MockClient 拋 SocketException：拋 network；不呼叫 clearDriveAccessToken()', () async {
      final _Fixture f = _create(handler: (_) async => throw const SocketException('network unreachable'));

      await expectLater(f.storage.find(email: _email), _throwsStorage(BackupStorageErrorCode.network));
      expect(f.auth.clearDriveAccessTokenCalls, isEmpty);
    });
  });
}

void testUpload() {
  group('upload', () {
    test('雲端沒有備份：先 files.list，再 POST /upload/drive/v3/files（multipart）；每個請求都帶 token', () async {
      final _Fixture f = _create(handler: _route());
      final File file = await _localFile(_content);

      await f.storage.upload(email: _email, file: file, properties: _properties());

      expect(_paths(f.requests), ['GET /drive/v3/files', 'POST /upload/drive/v3/files']);
      expect(f.requests[1].url.queryParameters['uploadType'], 'multipart');
      expect(f.requests.map((http.Request r) => r.headers['Authorization']), everyElement('Bearer $_token'));
    });

    test('雲端沒有備份：metadata 是 name、mimeType、parents 與 5 個屬性', () async {
      final _Fixture f = _create(handler: _route());
      final File file = await _localFile(_content);

      await f.storage.upload(email: _email, file: file, properties: _properties());

      expect(_parseMultipart(f.requests[1]).metadata, equals({
        'name': _fileName,
        'mimeType': 'application/octet-stream',
        'parents': ['appDataFolder'],
        'appProperties': _validProps(),
      }));
    });

    test('雲端已有備份（file-1）：先 files.list，再 PATCH /upload/drive/v3/files/file-1（multipart）；每個請求都帶 token', () async {
      final _Fixture f = _create(handler: _route(list: _oneFile(_validProps())));
      final File file = await _localFile(_content);

      await f.storage.upload(email: _email, file: file, properties: _properties());

      expect(_paths(f.requests), ['GET /drive/v3/files', 'PATCH /upload/drive/v3/files/file-1']);
      expect(f.requests[1].url.queryParameters['uploadType'], 'multipart');
      expect(f.requests.map((http.Request r) => r.headers['Authorization']), everyElement('Bearer $_token'));
    });

    test('雲端已有備份：metadata 只有 appProperties，沒有 parents', () async {
      final _Fixture f = _create(handler: _route(list: _oneFile(_validProps())));
      final File file = await _localFile(_content);

      await f.storage.upload(email: _email, file: file, properties: _properties());

      expect(_parseMultipart(f.requests[1]).metadata, equals({'appProperties': _validProps()}));
    });

    test('雲端有兩份：更新第一筆（file-1）', () async {
      final _Fixture f = _create(handler: _route(list: (_) async => _filesResponse([
        {'id': 'file-1', 'appProperties': _validProps(backupID: 'backup-1')},
        {'id': 'file-2', 'appProperties': _validProps(backupID: 'backup-2')},
      ])));
      final File file = await _localFile(_content);

      await f.storage.upload(email: _email, file: file, properties: _properties());

      expect(_paths(f.requests), ['GET /drive/v3/files', 'PATCH /upload/drive/v3/files/file-1']);
    });

    test('uploadedAt 傳入當地時間：送出同一時刻的 UTC，Z 結尾', () async {
      final _Fixture f = _create(handler: _route());
      final File file = await _localFile(_content);
      final DateTime local = DateTime.utc(2026, 10, 18, 1, 45).toLocal();

      await f.storage.upload(email: _email, file: file, properties: _properties(uploadedAt: local));

      final Map<String, Object?> metadata = _parseMultipart(f.requests[1]).metadata;
      expect((metadata['appProperties'] as Map<String, Object?>)['uploadedAt'], '2026-10-18T01:45:00.000Z');
    });

    test('檔案內容：base64 解碼後與本機檔案逐位元組相同', () async {
      final _Fixture f = _create(handler: _route());
      final File file = await _localFile(_content);

      await f.storage.upload(email: _email, file: file, properties: _properties());

      final _Multipart multipart = _parseMultipart(f.requests[1]);
      expect(multipart.mediaHeaders, contains('Content-Transfer-Encoding: base64'));
      expect(multipart.content, equals(_content));
    });

    test('本機檔案不存在：拋 failed；不送出上傳的請求', () async {
      final _Fixture f = _create(handler: _route());
      final File file = await _localFile(null);

      await expectLater(f.storage.upload(email: _email, file: file, properties: _properties()), _throwsStorage(BackupStorageErrorCode.failed));
      expect(_paths(f.requests), ['GET /drive/v3/files']);
    });

    test('files.list 回 500：拋 failed；不送出上傳的請求', () async {
      final _Fixture f = _create(handler: _route(list: (_) async => _errorResponse(500)));
      final File file = await _localFile(_content);

      await expectLater(f.storage.upload(email: _email, file: file, properties: _properties()), _throwsStorage(BackupStorageErrorCode.failed));
      expect(_paths(f.requests), ['GET /drive/v3/files']);
    });

    for (final bool exists in [false, true]) {
      test('上傳的請求回 500（雲端${exists ? '已有' : '沒有'}備份）：拋 failed，detail 包含 500', () async {
        final _Fixture f = _create(handler: _route(
          list: exists ? _oneFile(_validProps()) : null,
          upload: (_) async => _errorResponse(500),
        ));
        final File file = await _localFile(_content);

        await expectLater(f.storage.upload(email: _email, file: file, properties: _properties()), _throwsStorage(BackupStorageErrorCode.failed, detail: contains('500')));
        expect(_paths(f.requests), ['GET /drive/v3/files', exists ? 'PATCH /upload/drive/v3/files/file-1' : 'POST /upload/drive/v3/files']);
      });
    }
  });
}

void testDownload() {
  group('download', () {
    test('用查到的編號下載：先 files.list，再 GET /drive/v3/files/file-1，alt=media；每個請求都帶 token', () async {
      final _Fixture f = _create(handler: _route(list: _oneFile(_validProps())));
      final File destination = await _localFile(null);

      await f.storage.download(email: _email, destination: destination);

      expect(_paths(f.requests), ['GET /drive/v3/files', 'GET /drive/v3/files/file-1']);
      expect(f.requests[1].url.queryParameters['alt'], 'media');
      expect(f.requests.map((http.Request r) => r.headers['Authorization']), everyElement('Bearer $_token'));
    });

    test('下載的內容逐位元組寫進 destination', () async {
      final _Fixture f = _create(handler: _route(list: _oneFile(_validProps())));
      final File destination = await _localFile(null);

      await f.storage.download(email: _email, destination: destination);

      expect(await destination.readAsBytes(), equals(_content));
    });

    test('destination 原本的內容比較長：整份被覆蓋', () async {
      final _Fixture f = _create(handler: _route(list: _oneFile(_validProps())));
      final File destination = await _localFile(List<int>.filled(1000, 0xFF));

      await f.storage.download(email: _email, destination: destination);

      expect(await destination.readAsBytes(), equals(_content));
    });

    test('雲端有兩份：下載第一筆（file-1）', () async {
      final _Fixture f = _create(handler: _route(list: (_) async => _filesResponse([
        {'id': 'file-1', 'appProperties': _validProps(backupID: 'backup-1')},
        {'id': 'file-2', 'appProperties': _validProps(backupID: 'backup-2')},
      ])));
      final File destination = await _localFile(null);

      await f.storage.download(email: _email, destination: destination);

      expect(_paths(f.requests), ['GET /drive/v3/files', 'GET /drive/v3/files/file-1']);
    });

    test('雲端沒有備份：拋 failed，detail 包含「雲端沒有備份」；不送出下載的請求', () async {
      final _Fixture f = _create(handler: _route());
      final File destination = await _localFile(null);

      await expectLater(f.storage.download(email: _email, destination: destination), _throwsStorage(BackupStorageErrorCode.failed, detail: contains('雲端沒有備份')));
      expect(_paths(f.requests), ['GET /drive/v3/files']);
    });

    test('下載的請求回 500：拋 failed，detail 包含 500', () async {
      final _Fixture f = _create(handler: _route(
        list: _oneFile(_validProps()),
        download: (_) async => _errorResponse(500),
      ));
      final File destination = await _localFile(null);

      await expectLater(f.storage.download(email: _email, destination: destination), _throwsStorage(BackupStorageErrorCode.failed, detail: contains('500')));
      expect(_paths(f.requests), ['GET /drive/v3/files', 'GET /drive/v3/files/file-1']);
    });

    test('下載的請求拋 http.ClientException：拋 network', () async {
      final _Fixture f = _create(handler: _route(
        list: _oneFile(_validProps()),
        download: (_) async => throw http.ClientException('connection failed'),
      ));
      final File destination = await _localFile(null);

      await expectLater(f.storage.download(email: _email, destination: destination), _throwsStorage(BackupStorageErrorCode.network));
      expect(_paths(f.requests), ['GET /drive/v3/files', 'GET /drive/v3/files/file-1']);
    });
  });
}
