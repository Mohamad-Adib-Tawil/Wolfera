import 'dart:io';

import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wolfera/features/app/domin/repositories/prefs_repository.dart';
import 'package:wolfera/features/auth/data/data_sources/auth_datasource.dart';
import 'package:wolfera/features/auth/domain/use_cases/login_usecase.dart';
import 'package:wolfera/features/auth/domain/use_cases/logout_usecase.dart';
import 'package:wolfera/features/auth/domain/use_cases/register_usecase.dart';
import 'package:wolfera/features/auth/domain/use_cases/reset_password_usecase.dart';
import 'package:wolfera/features/auth/domain/use_cases/verification_usecase.dart';
import 'package:wolfera/features/auth/domain/use_cases/google_login_usecase.dart';
import 'package:wolfera/features/faviorate/data/favorite_repository.dart';
import 'package:wolfera/features/my_car/data/data_sources/my_car_datasouce.dart';
import 'package:wolfera/features/my_car/domain/usecases/sell_my_car_usecase.dart';
import 'package:wolfera/features/profile/data/data_sources/profile_datasource.dart';
import 'package:wolfera/features/profile/domain/use_cases/update_profile.dart';
import 'package:wolfera/features/search_and_filteration/presentation/manager/search_cubit/search_cubit.dart';
import 'package:wolfera/services/search_and_filters_service.dart';

// Datasource mocks
class MockAuthDatasource extends Mock implements AuthDatasource {}

class MockProfileDatasource extends Mock implements ProfileDatasource {}

class MockMyCarDatasource extends Mock implements MyCarDatasouce {}

// UseCase mocks
class MockLoginUsecase extends Mock implements LoginUsecase {}

class MockRegisterUsecase extends Mock implements RegisterUsecase {}

class MockLogoutUsecase extends Mock implements LogoutUsecase {}

class MockResetPasswordUsecase extends Mock implements ResetPasswordUsecase {}

class MockVerificationUsecase extends Mock implements VerificationUsecase {}

class MockGoogleLoginUsecase extends Mock implements GoogleLoginUsecase {}

class MockSellMyCarUsecase extends Mock implements SellMyCarUsecase {}

class MockUpdateProfileUsecase extends Mock implements UpdateProfileUsecase {}

// Repository mocks
class MockPrefsRepository extends Mock implements PrefsRepository {}

class MockFavoriteRepository extends Mock implements FavoriteRepository {}

// Service mocks
class MockSearchFilterService extends Mock implements SearchFilterService {}

// SharedPreferences mock (for FavoriteCubit tests)
class MockSharedPreferences extends Mock implements SharedPreferences {}

// Fallback values for mocktail
void registerFallbackValues() {
  registerFallbackValue(const LoginParams(email: '', password: ''));
  registerFallbackValue(const RegisterParams(
    fullName: '',
    email: '',
    phoneNumber: '',
    password: '',
  ));
  registerFallbackValue(const ResetPasswordParams(email: ''));
  registerFallbackValue(const UpdateProfileParams());
  registerFallbackValue(SellMyCarParams(
    userId: '',
    location: '',
    status: '',
    currency: '',
    carMaker: '',
    carModel: '',
    carEngine: '',
    carYear: '',
    carTransmission: '',
    carMileage: '',
    carFuelType: '',
    carTrim: '',
    carCylinders: '',
    carSeats: '',
    carPaintParts: '',
    carCondition: '',
    carPlate: '',
    carColor: '',
    carSeatMaterial: '',
    carWheels: '',
    carVehicleType: '',
    carInteriorColor: '',
    carExteriorColor: '',
    carSafety: const [],
    carExteriorFeatures: const [],
    carInteriorFeatures: const [],
    carDescription: '',
    carPrice: '',
    carLocation: '',
    carImages: const [],
  ));
  registerFallbackValue(<Map<String, dynamic>>[]);
  registerFallbackValue(<String, dynamic>{});
  registerFallbackValue(File(''));
  registerFallbackValue(SearchState.initial());
}
