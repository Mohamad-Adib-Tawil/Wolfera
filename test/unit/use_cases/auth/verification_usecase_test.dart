import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wolfera/core/api/result.dart';
import 'package:wolfera/features/auth/domain/use_cases/verification_usecase.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockAuthDatasource mockDatasource;
  late VerificationUsecase usecase;

  setUp(() {
    registerFallbackValues();
    mockDatasource = MockAuthDatasource();
    usecase = VerificationUsecase(mockDatasource);
  });

  test('returns Success(true) on successful verification resend', () async {
    when(() => mockDatasource.verification())
        .thenAnswer((_) async => const Success(true));

    final result = await usecase();

    expect(result.isSuccess, isTrue);
    expect(result.getDataWhenSuccess, isTrue);
  });

  test('calls datasource.verification once', () async {
    when(() => mockDatasource.verification())
        .thenAnswer((_) async => const Success(true));

    await usecase();

    verify(() => mockDatasource.verification()).called(1);
  });
}
