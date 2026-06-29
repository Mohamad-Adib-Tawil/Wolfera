import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wolfera/core/api/exceptions.dart';
import 'package:wolfera/core/api/result.dart';
import 'package:wolfera/features/auth/domain/use_cases/logout_usecase.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockAuthDatasource mockDatasource;
  late LogoutUsecase usecase;

  setUp(() {
    registerFallbackValues();
    mockDatasource = MockAuthDatasource();
    usecase = LogoutUsecase(source: mockDatasource);
  });

  test('returns Success(true) on successful logout', () async {
    when(() => mockDatasource.logout())
        .thenAnswer((_) async => const Success(true));

    final result = await usecase();

    expect(result.isSuccess, isTrue);
    expect(result.getDataWhenSuccess, isTrue);
  });

  test('returns Failure when logout fails', () async {
    when(() => mockDatasource.logout()).thenAnswer((_) async => Failure<bool>(
          AppException(message: 'Network error', exception: Exception()),
          message: 'Network error',
        ));

    final result = await usecase();

    expect(result.isFailure, isTrue);
  });

  test('calls datasource logout exactly once', () async {
    when(() => mockDatasource.logout())
        .thenAnswer((_) async => const Success(true));

    await usecase();

    verify(() => mockDatasource.logout()).called(1);
  });
}
