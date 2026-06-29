import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wolfera/core/api/exceptions.dart';
import 'package:wolfera/core/api/result.dart';
import 'package:wolfera/features/auth/domain/use_cases/register_usecase.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockAuthDatasource mockDatasource;
  late RegisterUsecase usecase;

  setUp(() {
    registerFallbackValues();
    mockDatasource = MockAuthDatasource();
    usecase = RegisterUsecase(mockDatasource);
  });

  const params = RegisterParams(
    fullName: 'Ahmed',
    email: 'ahmed@example.com',
    phoneNumber: '+971501234567',
    password: 'secure123',
  );

  test('returns Success when registration succeeds', () async {
    final fakeUser = User(
      id: 'new-uid',
      appMetadata: {},
      userMetadata: {'full_name': 'Ahmed'},
      aud: 'authenticated',
      createdAt: DateTime.now().toIso8601String(),
    );
    when(() => mockDatasource.register(any()))
        .thenAnswer((_) async => Success(fakeUser));

    final result = await usecase(params);

    expect(result.isSuccess, isTrue);
    expect(result.getDataWhenSuccess.id, 'new-uid');
  });

  test('returns Failure when email already exists', () async {
    final failure = Failure<User>(
      AppException(
          message: 'An account already exists for this email.',
          exception: Exception()),
      message: 'An account already exists for this email.',
    );
    when(() => mockDatasource.register(any())).thenAnswer((_) async => failure);

    final result = await usecase(params);

    expect(result.isFailure, isTrue);
  });

  test('delegates to datasource with correct params', () async {
    final fakeUser = User(
      id: 'uid',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: DateTime.now().toIso8601String(),
    );
    when(() => mockDatasource.register(any()))
        .thenAnswer((_) async => Success(fakeUser));

    await usecase(params);

    final captured = verify(() => mockDatasource.register(captureAny()))
        .captured
        .first as RegisterParams;
    expect(captured.email, 'ahmed@example.com');
    expect(captured.fullName, 'Ahmed');
  });
}
