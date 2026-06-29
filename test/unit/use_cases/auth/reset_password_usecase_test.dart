import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wolfera/core/api/exceptions.dart';
import 'package:wolfera/core/api/result.dart';
import 'package:wolfera/features/auth/domain/use_cases/reset_password_usecase.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockAuthDatasource mockDatasource;
  late ResetPasswordUsecase usecase;

  setUp(() {
    registerFallbackValues();
    mockDatasource = MockAuthDatasource();
    usecase = ResetPasswordUsecase(mockDatasource);
  });

  const params = ResetPasswordParams(email: 'user@example.com');

  test('returns Success(true) when email exists and reset email is sent',
      () async {
    when(() => mockDatasource.resetPassword(any()))
        .thenAnswer((_) async => const Success(true));

    final result = await usecase(params);

    expect(result.isSuccess, isTrue);
    expect(result.getDataWhenSuccess, isTrue);
  });

  test('returns Success(false) when email does not exist', () async {
    when(() => mockDatasource.resetPassword(any()))
        .thenAnswer((_) async => const Success(false));

    final result = await usecase(params);

    expect(result.isSuccess, isTrue);
    expect(result.getDataWhenSuccess, isFalse);
  });

  test('returns Failure on network error', () async {
    when(() => mockDatasource.resetPassword(any()))
        .thenAnswer((_) async => Failure<bool>(
              AppNetworkException(
                reason: AppNetworkExceptionReason.noInternet,
                exception: Exception(),
              ),
              message: 'No internet',
            ));

    final result = await usecase(params);

    expect(result.isFailure, isTrue);
  });

  test('passes email string to datasource', () async {
    when(() => mockDatasource.resetPassword(any()))
        .thenAnswer((_) async => const Success(true));

    await usecase(params);

    final captured =
        verify(() => mockDatasource.resetPassword(captureAny())).captured.first;
    expect(captured, 'user@example.com');
  });
}
