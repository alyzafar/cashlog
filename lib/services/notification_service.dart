import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  bool _isInitializing = false;

  // Callback for when a notification is tapped
  static Function(String, String, double?)? onNotificationTapped;

  Future<void> initialize({Function(String, String, double?)? onTap}) async {
    if (_isInitialized || _isInitializing) return;
    
    _isInitializing = true;
    
    try {
      tz.initializeTimeZones();

      // Store the callback
      if (onTap != null) {
        onNotificationTapped = onTap;
      }

      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

      const initSettings = InitializationSettings(
        android: androidSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          _handleNotificationTap(response);
        },
      );

      // Initialize Android Alarm Manager in background
      await AndroidAlarmManager.initialize();

      await _requestPermissions();
      _isInitialized = true;
    } catch (e) {
      print('NotificationService initialization error: $e');
    } finally {
      _isInitializing = false;
    }
  }

  void _handleNotificationTap(NotificationResponse response) {
    try {
      // Extract note details from the notification payload
      final String? title = response.payload?.split('|||').firstOrNull;
      final String? body = response.payload?.split('|||').elementAtOrNull(1);
      final String? amountString = response.payload?.split('|||').elementAtOrNull(2);
      
      double? amount;
      if (amountString != null && amountString != 'null' && amountString.isNotEmpty) {
        amount = double.tryParse(amountString);
      }

      // Call the callback if it's set
      if (title != null && body != null && onNotificationTapped != null) {
        onNotificationTapped!(title, body, amount);
      }
    } catch (e) {
      print('Error handling notification tap: $e');
    }
  }

  Future<void> _requestPermissions() async {
    try {
      final androidImplementation =
          _notifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        await androidImplementation.requestNotificationsPermission();
      }
    } catch (e) {
      print('Error requesting permissions: $e');
    }
  }

  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    required double? amount,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (scheduledDate.isBefore(DateTime.now())) {
      throw Exception('Cannot schedule notification in the past');
    }

    // Use android_alarm_manager_plus for Android
    await _scheduleWithAlarmManager(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      amount: amount,
    );
  }

  /// Schedule using android_alarm_manager_plus (for Android with fallback)
  Future<void> _scheduleWithAlarmManager({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    required double? amount,
  }) async {
    try {
      // First try exact alarm
      await AndroidAlarmManager.oneShot(
        scheduledDate.difference(DateTime.now()),
        id,
        _showScheduledNotification,
        params: {
          'id': id,
          'title': title,
          'body': body,
          'amount': amount?.toString() ?? '',
        },
        exact: true,
        wakeup: true,
      );
    } catch (e) {
      // If exact alarm fails (permission issues), fallback to inexact alarm
      if (e.toString().contains('exact_alarms_not_permitted')) {
        await AndroidAlarmManager.oneShot(
          scheduledDate.difference(DateTime.now()),
          id,
          _showScheduledNotification,
          params: {
            'id': id,
            'title': title,
            'body': body,
            'amount': amount?.toString() ?? '',
          },
          exact: false,
          wakeup: false,
        );
        // Throw a specific exception that the UI can handle gracefully
        throw Exception('Reminder scheduled approximately (exact timing requires permission)');
      } else {
        // For other errors, try the flutter_local_notifications as final fallback
        try {
          await _scheduleWithFlutterLocalNotifications(
            id: id,
            title: title,
            body: body,
            scheduledDate: scheduledDate,
            amount: amount,
          );
        } catch (fallbackError) {
          // If everything fails, rethrow the original error
          rethrow;
        }
      }
    }
  }

  /// Fallback method using flutter_local_notifications
  Future<void> _scheduleWithFlutterLocalNotifications({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    required double? amount,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'cashlog_reminders',
      'Financial Reminders',
      channelDescription: 'Notifications for financial reminders',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      enableVibration: true,
      playSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    // Include payload with note details for tapping
    final payload = '$title|||$body|||${amount?.toString() ?? ''}';

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(scheduledDate, tz.local),
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  /// Static method that will be called when alarm triggers
  @pragma('vm:entry-point')
  static Future<void> _showScheduledNotification(Map<String, dynamic> params) async {
    try {
      // This method runs in a separate isolate when the alarm triggers
      final int id = params['id'];
      final String title = params['title'];
      final String body = params['body'];
      final String amountString = params['amount'] ?? '';

      // Re-initialize notifications in this isolate
      final FlutterLocalNotificationsPlugin notifications = FlutterLocalNotificationsPlugin();
      
      // Initialize with the same settings
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      
      const initSettings = InitializationSettings(
        android: androidSettings,
      );

      await notifications.initialize(initSettings);

      // Show the notification
      const androidDetails = AndroidNotificationDetails(
        'cashlog_reminders',
        'Financial Reminders',
        channelDescription: 'Notifications for financial reminders',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        enableVibration: true,
        playSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
      );

      // Include payload with note details for tapping
      final payload = '$title|||$body|||$amountString';

      await notifications.show(id, title, body, notificationDetails, payload: payload);
    } catch (e) {
      print('Error in _showScheduledNotification: $e');
    }
  }

  Future<void> cancelNotification(int id) async {
    if (!_isInitialized) {
      await initialize();
    }
    
    try {
      // Cancel both the notification and the alarm
      await _notifications.cancel(id);
      await AndroidAlarmManager.cancel(id);
    } catch (e) {
      print('Error canceling notification: $e');
    }
  }

  Future<void> cancelAllNotifications() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    try {
      await _notifications.cancelAll();
    } catch (e) {
      print('Error canceling all notifications: $e');
    }
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    double? amount,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      const androidDetails = AndroidNotificationDetails(
        'cashlog_reminders',
        'Financial Reminders',
        channelDescription: 'Notifications for financial reminders',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        enableVibration: true,
        playSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
      );

      // Include payload with note details for tapping
      final payload = '$title|||$body|||${amount?.toString() ?? ''}';

      await _notifications.show(id, title, body, notificationDetails, payload: payload);
    } catch (e) {
      print('Error showing notification: $e');
    }
  }

  /// Set the callback for notification taps
  void setNotificationTapCallback(Function(String, String, double?) onTap) {
    onNotificationTapped = onTap;
  }
}