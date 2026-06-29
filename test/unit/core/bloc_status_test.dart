import 'package:flutter_test/flutter_test.dart';
import 'package:wolfera/common/models/page_state/bloc_status.dart';

void main() {
  group('BlocStatus', () {
    test('loading state is recognized', () {
      const s = BlocStatus.loading();
      expect(s.isLoading(), isTrue);
      expect(s.isSuccess(), isFalse);
      expect(s.isFail(), isFalse);
      expect(s.isInitial(), isFalse);
      expect(s.error, isNull);
    });

    test('success state is recognized', () {
      const s = BlocStatus.success();
      expect(s.isSuccess(), isTrue);
      expect(s.isLoading(), isFalse);
      expect(s.isFail(), isFalse);
      expect(s.error, isNull);
    });

    test('fail state carries error', () {
      const s = BlocStatus.fail(error: 'something went wrong');
      expect(s.isFail(), isTrue);
      expect(s.isLoading(), isFalse);
      expect(s.isSuccess(), isFalse);
      expect(s.error, 'something went wrong');
    });

    test('fail state with null error', () {
      const s = BlocStatus.fail(error: null);
      expect(s.isFail(), isTrue);
      expect(s.error, isNull);
    });

    test('initial state is recognized', () {
      const s = BlocStatus.initial();
      expect(s.isInitial(), isTrue);
      expect(s.isLoading(), isFalse);
      expect(s.isSuccess(), isFalse);
      expect(s.isFail(), isFalse);
    });
  });
}
