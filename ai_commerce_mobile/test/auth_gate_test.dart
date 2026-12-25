
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../lib/main.dart';
import '../lib/features/auth/presentation/providers/auth_notifier.dart';
import '../lib/features/auth/data/repositories/auth_repository.dart';
import '../lib/features/auth/data/models/auth_response_model.dart';
import '../lib/features/auth/data/models/user_model.dart';
import '../lib/features/products/presentation/providers/product_notifier.dart';
import '../lib/features/products/data/models/canonical_product_model.dart';
import '../lib/features/dashboard/presentation/screens/dashboard_screen.dart';

class FakeAuthRepository implements AuthRepository {
  Completer<AuthResponseModel>? loginCompleter;

  final AuthResponseModel response = AuthResponseModel(
    user: const UserModel(
      id: 1,
      name: 'Test Merchant',
      email: 'test@example.com',
    ),
    token: 'test-token',
  );

  @override
  Future<bool> isAuthenticated() async => false;

  @override
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) {
    return loginCompleter?.future ?? Future.value(response);
  }

  @override
  Future<AuthResponseModel> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    return response;
  }

  @override
  Future<UserModel> getCurrentUser() async => response.user;

  @override
  Future<void> logout() async {}
}

void main() {
  late FakeAuthRepository repository;

  setUp(() {
    repository = FakeAuthRepository();
  });

  Widget createTestApp() {
    return ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith(
          (ref) => AuthNotifier(repository: repository),
        ),
        productsListProvider.overrideWith(
          (ref, search) async => const PaginatedProductsModel(
            items: [],
            meta: PaginationMetaModel(
              currentPage: 1,
              perPage: 15,
              total: 0,
              lastPage: 1,
              hasMore: false,
            ),
          ),
        ),
      ],
      child: const MaterialApp(
        home: AuthGate(),
      ),
    );
  }

  testWidgets('Unauthenticated user sees LoginScreen', (tester) async {
    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_email_field')), findsOneWidget);
    expect(find.byKey(const Key('login_password_field')), findsOneWidget);
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
  });

  testWidgets('Login displays loading indicator while request is pending',
      (tester) async {
    repository.loginCompleter = Completer<AuthResponseModel>();

    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'test@example.com',
    );

    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Password123!',
    );

    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.loginCompleter!.complete(repository.response);

    await tester.pumpAndSettle();
  });

  testWidgets('Successful login opens DashboardScreen', (tester) async {
    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'test@example.com',
    );

    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Password123!',
    );

    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
  });
}
