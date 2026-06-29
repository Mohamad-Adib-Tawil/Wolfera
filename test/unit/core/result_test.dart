import 'package:flutter_test/flutter_test.dart';
import 'package:wolfera/core/api/exceptions.dart';
import 'package:wolfera/core/api/result.dart';

void main() {
  group('Result', () {
    const successValue = 42;
    final failure = Failure<int>(
      AppException(message: 'error', exception: Exception()),
      message: 'error message',
    );
    const success = Success<int>(successValue);

    group('Success', () {
      test('isSuccess returns true', () {
        expect(success.isSuccess, isTrue);
      });

      test('isFailure returns false', () {
        expect(success.isFailure, isFalse);
      });

      test('getDataWhenSuccess returns value', () {
        expect(success.getDataWhenSuccess, equals(successValue));
      });

      test('getDataWhenSuccessOrNull returns value', () {
        expect(success.getDataWhenSuccessOrNull, equals(successValue));
      });

      test('getSuccessOrNull returns Success', () {
        expect(success.getSuccessOrNull, isA<Success<int>>());
      });

      test('getFailureOrNull returns null', () {
        expect(success.getFailureOrNull, isNull);
      });

      test('fold calls onSuccess', () {
        String? called;
        success.fold(
          (_, __) => called = 'failure',
          (v) => called = 'success:$v',
        );
        expect(called, 'success:$successValue');
      });
    });

    group('Failure', () {
      test('isFailure returns true', () {
        expect(failure.isFailure, isTrue);
      });

      test('isSuccess returns false', () {
        expect(failure.isSuccess, isFalse);
      });

      test('getFailureOrNull returns Failure', () {
        expect(failure.getFailureOrNull, isA<Failure<int>>());
      });

      test('getSuccessOrNull returns null', () {
        expect(failure.getSuccessOrNull, isNull);
      });

      test('getDataWhenSuccessOrNull returns null', () {
        expect(failure.getDataWhenSuccessOrNull, isNull);
      });

      test('fold calls onFailure with exception and message', () {
        String? called;
        failure.fold(
          (ex, msg) => called = 'failure:$msg',
          (_) => called = 'success',
        );
        expect(called, 'failure:error message');
      });
    });
  });

  group('AppException', () {
    test('noInternetConnection returns true for noInternet reason', () {
      final e = AppNetworkException(
        reason: AppNetworkExceptionReason.noInternet,
        exception: Exception(),
      );
      expect(e.noInternetConnection, isTrue);
    });

    test('noInternetConnection returns false for other reasons', () {
      final e = AppNetworkException(
        reason: AppNetworkExceptionReason.serverError,
        exception: Exception(),
      );
      expect(e.noInternetConnection, isFalse);
    });

    test('isThis returns true when reason matches', () {
      final e = AppNetworkException(
        reason: AppNetworkExceptionReason.timedOut,
        exception: Exception(),
      );
      expect(e.isThis(AppNetworkExceptionReason.timedOut), isTrue);
    });

    test('validateStatusCode evaluator works correctly', () {
      final e = AppNetworkResponseException<Exception, dynamic>(
        exception: Exception(),
        statusCode: 404,
      );
      expect(e.validateStatusCode((code) => code >= 400), isTrue);
      expect(e.validateStatusCode((code) => code >= 500), isFalse);
    });

    test('validateStatusCode returns false when statusCode is null', () {
      final e = AppNetworkResponseException<Exception, dynamic>(
        exception: Exception(),
        statusCode: null,
      );
      expect(e.validateStatusCode((code) => code >= 200), isFalse);
    });

    test('copyWith updates message', () {
      final original = AppException<Exception>(
        message: 'original',
        exception: Exception(),
      );
      final updated = original.copyWith(message: 'updated');
      expect(updated.message, 'updated');
    });
  });
}
