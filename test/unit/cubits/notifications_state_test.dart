import 'package:flutter_test/flutter_test.dart';
import 'package:wolfera/features/notifications/presentation/manager/notifications_cubit.dart';

void main() {
  group('NotificationsState', () {
    test('initial state has empty notifications and zero unread', () {
      const state = NotificationsState();
      expect(state.notifications, isEmpty);
      expect(state.unreadCount, 0);
      expect(state.isLoading, isFalse);
      expect(state.error, isNull);
    });

    test('copyWith updates notifications list', () {
      const initial = NotificationsState();
      final notif = {'id': 'n1', 'title': 'Test', 'read_at': null};
      final updated = initial.copyWith(notifications: [notif]);

      expect(updated.notifications.length, 1);
      expect(updated.notifications.first['id'], 'n1');
      expect(updated.unreadCount, 0); // unchanged
    });

    test('copyWith updates unreadCount', () {
      const initial = NotificationsState();
      final updated = initial.copyWith(unreadCount: 5);

      expect(updated.unreadCount, 5);
      expect(updated.notifications, isEmpty);
    });

    test('copyWith sets isLoading', () {
      const initial = NotificationsState();
      final loading = initial.copyWith(isLoading: true);

      expect(loading.isLoading, isTrue);
    });

    test('copyWith sets error', () {
      const initial = NotificationsState();
      final errored = initial.copyWith(error: 'Failed to load');

      expect(errored.error, 'Failed to load');
    });

    test('copyWith clears error when null is passed', () {
      const initial = NotificationsState(error: 'Previous error');
      final cleared = initial.copyWith(error: null);

      expect(cleared.error, isNull);
    });

    test('copyWith preserves unchanged fields', () {
      final notif = {'id': 'n1'};
      final state = NotificationsState(
        notifications: [notif],
        unreadCount: 3,
        isLoading: false,
        error: null,
      );

      final updated = state.copyWith(isLoading: true);
      expect(updated.notifications, equals([notif]));
      expect(updated.unreadCount, 3);
      expect(updated.error, isNull);
    });
  });
}
