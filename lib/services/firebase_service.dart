import 'dart:async';

import 'package:wolfera/services/supabase_service.dart';
import 'package:wolfera/services/push_messaging_service.dart';

class AppService {
  static AppService? _instance;
  static bool _initialized = false;

  AppService._internal();

  static AppService get instance {
    _instance ??= AppService._internal();
    return _instance!;
  }

  static Future<void> initializeApp() async {
    if (_initialized) return;
    await SupabaseService.initialize();
    _initialized = true;

    // FCM/local-notification setup is independent from the first frame. Start
    // it in the background so a slow permissions or Firebase handshake cannot
    // delay runApp(). PushMessagingService handles its own failures.
    unawaited(PushMessagingService.initialize().catchError((_) {}));
  }

  // Notification methods can be implemented with local notifications
  static Future<void> requestPermission() async {
    // Implementation for local notifications permission
  }

  static Future<void> subscribeToTopic(String topic) async {
    // Implementation for topic subscription if needed
  }

  static Future<void> unsubscribeFromTopic(String topic) async {
    // Implementation for topic unsubscription if needed
  }
}
