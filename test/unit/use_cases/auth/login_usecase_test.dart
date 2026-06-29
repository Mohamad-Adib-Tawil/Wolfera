import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wolfera/core/api/exceptions.dart';
import 'package:wolfera/core/api/result.dart';
import 'package:wolfera/features/auth/domain/use_cases/login_usecase.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockAuthDatasource mockDatasource;
  late LoginUsecase usecase;

  setUp(() {
    registerFallbackValues();
    mockDatasource = MockAuthDatasource();
    usecase = LoginUsecase(mockDatasource);
  });

  const params = LoginParams(email: 'test@example.com', password: 'pass1234');

  test('returns Success when datasource succeeds', () async {
    final fakeUser = User(
      id: 'uid',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: DateTime.now().toIso8601String(),
    );
    when(() => mockDatasource.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        )).thenAnswer((_) async => Success(fakeUser));

    final result = await usecase(params);

    expect(result.isSuccess, isTrue);
    expect(result.getDataWhenSuccess, equals(fakeUser));
  });

  test('returns Failure when datasource fails', () async {
    final failure = Failure<User>(
      AppException(message: 'Invalid credentials', exception: Exception()),
      message: 'Invalid credentials',
    );
    when(() => mockDatasource.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        )).thenAnswer((_) async => failure);

    final result = await usecase(params);

    expect(result.isFailure, isTrue);
    expect(result.getFailureOrNull?.message, 'Invalid credentials');
  });

  test('calls datasource with correct email and password', () async {
    final fakeUser = User(
      id: 'uid',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: DateTime.now().toIso8601String(),
    );
    when(() => mockDatasource.login(
          email: 'test@example.com',
          password: 'pass1234',
        )).thenAnswer((_) async => Success(fakeUser));

    await usecase(params);

    verify(() => mockDatasource.login(
          email: 'test@example.com',
          password: 'pass1234',
        )).called(1);
  });
}
