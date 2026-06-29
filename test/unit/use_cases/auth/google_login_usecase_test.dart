import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wolfera/core/api/result.dart';
import 'package:wolfera/features/auth/domain/use_cases/google_login_usecase.dart';

import '../../../helpers/mocks.dart';

// Use the NoParams from this file's scope to match the usecase's expectation.
class _NoParams {
  const _NoParams();
}

void main() {
  late MockAuthDatasource mockDatasource;
  late GoogleLoginUsecase usecase;

  setUp(() {
    registerFallbackValues();
    mockDatasource = MockAuthDatasource();
    usecase = GoogleLoginUsecase(mockDatasource);
  });

  test('returns Success with user on successful Google login', () async {
    final fakeUser = User(
      id: 'google-uid',
      appMetadata: {'provider': 'google'},
      userMetadata: {'full_name': 'Google User'},
      aud: 'authenticated',
      createdAt: DateTime.now().toIso8601String(),
    );
    when(() => mockDatasource.loginWithGoogle())
        .thenAnswer((_) async => Success(fakeUser));

    final result = await usecase(NoParams());

    expect(result.isSuccess, isTrue);
    expect(result.getDataWhenSuccess.id, 'google-uid');
  });

  test('calls datasource.loginWithGoogle once', () async {
    final fakeUser = User(
      id: 'google-uid',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: DateTime.now().toIso8601String(),
    );
    when(() => mockDatasource.loginWithGoogle())
        .thenAnswer((_) async => Success(fakeUser));

    await usecase(NoParams());

    verify(() => mockDatasource.loginWithGoogle()).called(1);
  });
}
