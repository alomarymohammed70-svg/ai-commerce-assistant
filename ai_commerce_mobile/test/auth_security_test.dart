import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ai_commerce_mobile/core/errors/failure.dart';
import 'package:ai_commerce_mobile/core/network/api_client.dart';
import 'package:ai_commerce_mobile/core/storage/secure_storage_service.dart';
import 'package:ai_commerce_mobile/features/auth/data/repositories/auth_repository.dart';

class _FakeSecureStorageService extends SecureStorageService {
  String? token = 'existing-valid-token';
  int clearCalls = 0;

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> clearAuthData() async {
    clearCalls++;
    token = null;
  }
}

class _UnauthorizedAdapter implements HttpClientAdapter {
  String? authorizationHeader;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    authorizationHeader = options.headers['Authorization']?.toString();

    return ResponseBody.fromString(
      jsonEncode({'message': 'Unauthorized'}),
      401,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiClient _createClient(
  _FakeSecureStorageService storage,
  _UnauthorizedAdapter adapter,
) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'));

  dio.httpClientAdapter = adapter;

  return ApiClient(storage: storage, customDio: dio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('failed login must preserve the existing token', () async {
    final storage = _FakeSecureStorageService();
    final adapter = _UnauthorizedAdapter();
    final client = _createClient(storage, adapter);

    final repository = AuthRepositoryImpl(apiClient: client, storage: storage);

    await expectLater(
      repository.login(email: 'user@example.com', password: 'wrong-password'),
      throwsA(isA<AuthFailure>()),
    );

    expect(adapter.authorizationHeader, isNull);
    expect(storage.clearCalls, 0);
    expect(storage.token, 'existing-valid-token');
  });

  test('public request must not send token or clear session on 401', () async {
    final storage = _FakeSecureStorageService();
    final adapter = _UnauthorizedAdapter();
    final client = _createClient(storage, adapter);

    await expectLater(client.get('/products'), throwsA(isA<AuthFailure>()));

    expect(adapter.authorizationHeader, isNull);
    expect(storage.clearCalls, 0);
    expect(storage.token, 'existing-valid-token');
  });

  test('protected request sends token and clears session on 401', () async {
    final storage = _FakeSecureStorageService();
    final adapter = _UnauthorizedAdapter();
    final client = _createClient(storage, adapter);

    await expectLater(
      client.get('/market-research/ebay/search', requiresAuth: true),
      throwsA(isA<AuthFailure>()),
    );

    expect(adapter.authorizationHeader, 'Bearer existing-valid-token');
    expect(storage.clearCalls, 1);
    expect(storage.token, isNull);
  });
}
