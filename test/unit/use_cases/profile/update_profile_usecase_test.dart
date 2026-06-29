import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wolfera/core/api/exceptions.dart';
import 'package:wolfera/core/api/result.dart';
import 'package:wolfera/features/profile/domain/use_cases/update_profile.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockProfileDatasource mockDatasource;
  late UpdateProfileUsecase usecase;

  setUp(() {
    registerFallbackValues();
    mockDatasource = MockProfileDatasource();
    usecase = UpdateProfileUsecase(mockDatasource);
  });

  test('returns Success with updated user', () async {
    final fakeUser = User(
      id: 'uid',
      appMetadata: {},
      userMetadata: {'display_name': 'New Name'},
      aud: 'authenticated',
      createdAt: DateTime.now().toIso8601String(),
    );
    when(() => mockDatasource.updateProfile(any()))
        .thenAnswer((_) async => Success(fakeUser));

    const params = UpdateProfileParams(displayName: 'New Name');
    final result = await usecase(params);

    expect(result.isSuccess, isTrue);
    expect(result.getDataWhenSuccess.userMetadata?['display_name'], 'New Name');
  });

  test('returns Failure on profile update error', () async {
    when(() => mockDatasource.updateProfile(any()))
        .thenAnswer((_) async => Failure<User>(
              AppException(message: 'Update failed', exception: Exception()),
              message: 'Update failed',
            ));

    const params = UpdateProfileParams(displayName: 'Name');
    final result = await usecase(params);

    expect(result.isFailure, isTrue);
    expect(result.getFailureOrNull?.message, 'Update failed');
  });

  test('delegates to datasource with correct params', () async {
    final fakeUser = User(
      id: 'uid',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: DateTime.now().toIso8601String(),
    );
    when(() => mockDatasource.updateProfile(any()))
        .thenAnswer((_) async => Success(fakeUser));

    const params = UpdateProfileParams(
      displayName: 'Ahmed',
      email: 'ahmed@example.com',
      phoneNumber: '+971501234567',
    );
    await usecase(params);

    final captured = verify(() => mockDatasource.updateProfile(captureAny()))
        .captured
        .first as UpdateProfileParams;
    expect(captured.displayName, 'Ahmed');
    expect(captured.email, 'ahmed@example.com');
  });
}
