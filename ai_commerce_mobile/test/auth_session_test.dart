import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_commerce_mobile/core/network/api_client.dart';
import 'package:ai_commerce_mobile/core/providers/core_providers.dart';
import 'package:ai_commerce_mobile/core/storage/secure_storage_service.dart';
import 'package:ai_commerce_mobile/features/auth/data/models/auth_response_model.dart';
import 'package:ai_commerce_mobile/features/auth/data/models/user_model.dart';
import 'package:ai_commerce_mobile/features/auth/data/repositories/auth_repository.dart';
import 'package:ai_commerce_mobile/features/auth/presentation/providers/auth_notifier.dart';

class _FakeStorage extends SecureStorageService {
  String? token = 'valid-token';
  int clearCalls = 0;

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> clearAuthData() async {
    clearCalls++;
    token = null;
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<bool> isAuthenticated() async => true;

  @override
  Future<UserModel> getCurrentUser() async {
    return const UserModel(id: 1, name: 'Test User', email: 'test@example.com');
  }

  @override
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<AuthResponseModel> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {}
}

class _UnauthorizedAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('401 response changes Riverpod auth state to Unauthenticated', () async {
    final storage = _FakeStorage();
    final adapter = _UnauthorizedAdapter();

    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        apiClientProvider.overrideWith((ref) {
          final dio = Dio(
            BaseOptions(baseUrl: 'https://api.example.test/api/v1'),
          );

          dio.httpClientAdapter = adapter;

          return ApiClient(
            storage: storage,
            customDio: dio,
            onSessionExpired: () {
              ref.read(sessionExpiredSignalProvider.notifier).state++;
            },
          );
        }),
      ],
    );

    addTearDown(container.dispose);

    // إنشاء AuthNotifier وتشغيل فحص الجلسة.
    container.read(authNotifierProvider.notifier);

    await Future<void>.delayed(Duration.zero);

    expect(container.read(authNotifierProvider), isA<Authenticated>());

    // إرسال طلب محمي يتلقى 401.
    await expectLater(
      container.read(apiClientProvider).get('/protected', requiresAuth: true),
      throwsA(anything),
    );

    // التأكد من حذف الرمز.
    expect(storage.clearCalls, 1);
    expect(storage.token, isNull);

    // التأكد من تحديث حالة Riverpod تلقائيًا.
    expect(container.read(authNotifierProvider), isA<Unauthenticated>());
  });
}
