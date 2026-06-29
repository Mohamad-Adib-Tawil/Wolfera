import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wolfera/core/api/exceptions.dart';
import 'package:wolfera/core/api/result.dart';
import 'package:wolfera/features/my_car/domain/usecases/sell_my_car_usecase.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockMyCarDatasource mockDatasource;
  late SellMyCarUsecase usecase;

  setUp(() {
    registerFallbackValues();
    mockDatasource = MockMyCarDatasource();
    usecase = SellMyCarUsecase(mockDatasource);
  });

  SellMyCarParams buildParams() => SellMyCarParams(
        userId: 'user-001',
        location: 'UAE',
        status: 'active',
        currency: 'AED',
        carMaker: 'Toyota',
        carModel: 'Camry',
        carEngine: '2.5',
        carYear: '2022',
        carTransmission: 'Automatic',
        carMileage: '35000',
        carFuelType: 'Petrol',
        carTrim: 'XLE',
        carCylinders: '4',
        carSeats: '5',
        carPaintParts: '',
        carCondition: 'Used',
        carPlate: 'ABC 123',
        carColor: 'White',
        carSeatMaterial: 'Leather',
        carWheels: 'Alloy',
        carVehicleType: 'Sedan',
        carInteriorColor: 'Black',
        carExteriorColor: 'White',
        carSafety: ['ABS', 'Airbags'],
        carExteriorFeatures: ['Sunroof'],
        carInteriorFeatures: ['Bluetooth'],
        carDescription: 'Well maintained car.',
        carPrice: '75000',
        carLocation: 'Dubai',
        carImages: [],
      );

  test('returns Success(true) when car is listed successfully', () async {
    when(() => mockDatasource.sellMyCar(any()))
        .thenAnswer((_) async => const Success(true));

    final result = await usecase(buildParams());

    expect(result.isSuccess, isTrue);
    expect(result.getDataWhenSuccess, isTrue);
  });

  test('returns Failure when listing fails', () async {
    when(() => mockDatasource.sellMyCar(any()))
        .thenAnswer((_) async => Failure<bool>(
              AppException(
                  message: 'Upload failed',
                  exception: Exception('Upload failed')),
              message: 'Upload failed',
            ));

    final result = await usecase(buildParams());

    expect(result.isFailure, isTrue);
  });

  test('toMapWithUrls builds correct map', () {
    final params = buildParams();
    final map = params.toMapWithUrls(['https://example.com/car.jpg']);

    expect(map['brand'], 'Toyota');
    expect(map['model'], 'Camry');
    expect(map['year'], 2022);
    expect(map['price'], 75000.0);
    expect(map['currency'], 'AED');
    expect(map['listing_type'], 'sale');
    expect(map['main_image_url'], 'https://example.com/car.jpg');
    expect(map['image_urls'], contains('https://example.com/car.jpg'));
    expect(map['title'], '2022 Toyota Camry');
  });

  test('toMapWithUrls with empty images returns null main_image_url', () {
    final params = buildParams();
    final map = params.toMapWithUrls([]);

    expect(map['main_image_url'], isNull);
    expect(map['image_urls'], isEmpty);
  });
}
