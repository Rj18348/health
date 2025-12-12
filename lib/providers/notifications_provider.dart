import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class DailyActivity {
  final String id;
  final String userId;
  final String type; // water, exercise, medication, sleep, etc.
  final String title;
  final String description;
  final int targetValue;
  final int currentValue;
  final DateTime date;
  final bool isCompleted;

  DailyActivity({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.description,
    required this.targetValue,
    required this.currentValue,
    required this.date,
    required this.isCompleted,
  });

  factory DailyActivity.fromJson(Map<String, dynamic> json) {
    return DailyActivity(
      id: json['id'],
      userId: json['userId'],
      type: json['type'],
      title: json['title'],
      description: json['description'],
      targetValue: json['targetValue'],
      currentValue: json['currentValue'],
      date: DateTime.parse(json['date']),
      isCompleted: json['isCompleted'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'type': type,
      'title': title,
      'description': description,
      'targetValue': targetValue,
      'currentValue': currentValue,
      'date': date.toIso8601String(),
      'isCompleted': isCompleted,
    };
  }

  double get progress => targetValue > 0 ? currentValue / targetValue : 0.0;
}

class MedicationReminder {
  final String id;
  final String userId;
  final String medicationName;
  final String dosage;
  final List<TimeOfDay> reminderTimes;
  final DateTime startDate;
  final DateTime? endDate;
  final bool isActive;
  final String notes;

  MedicationReminder({
    required this.id,
    required this.userId,
    required this.medicationName,
    required this.dosage,
    required this.reminderTimes,
    required this.startDate,
    this.endDate,
    required this.isActive,
    required this.notes,
  });

  factory MedicationReminder.fromJson(Map<String, dynamic> json) {
    return MedicationReminder(
      id: json['id'],
      userId: json['userId'],
      medicationName: json['medicationName'],
      dosage: json['dosage'],
      reminderTimes: (json['reminderTimes'] as List<dynamic>?)
          ?.map((time) => TimeOfDay(
              hour: int.parse(time.split(':')[0]),
              minute: int.parse(time.split(':')[1])))
          .toList() ?? [],
      startDate: DateTime.parse(json['startDate']),
      endDate: json['endDate'] != null ? DateTime.parse(json['endDate']) : null,
      isActive: json['isActive'] ?? true,
      notes: json['notes'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'medicationName': medicationName,
      'dosage': dosage,
      'reminderTimes': reminderTimes.map((time) => '${time.hour}:${time.minute}').toList(),
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'isActive': isActive,
      'notes': notes,
    };
  }
}

class HabitStreak {
  final String habitId;
  final int currentStreak;
  final int longestStreak;
  final DateTime lastCompleted;
  final int totalCompletions;

  HabitStreak({
    required this.habitId,
    required this.currentStreak,
    required this.longestStreak,
    required this.lastCompleted,
    required this.totalCompletions,
  });

  factory HabitStreak.fromJson(Map<String, dynamic> json) {
    return HabitStreak(
      habitId: json['habitId'],
      currentStreak: json['currentStreak'] ?? 0,
      longestStreak: json['longestStreak'] ?? 0,
      lastCompleted: DateTime.parse(json['lastCompleted']),
      totalCompletions: json['totalCompletions'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'habitId': habitId,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'lastCompleted': lastCompleted.toIso8601String(),
      'totalCompletions': totalCompletions,
    };
  }
}

class NotificationsProvider with ChangeNotifier {
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  List<DailyActivity> _dailyActivities = [];
  List<MedicationReminder> _medicationReminders = [];
  Map<String, HabitStreak> _habitStreaks = {};
  bool _notificationsEnabled = true;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<DailyActivity> get dailyActivities => _dailyActivities;
  List<MedicationReminder> get medicationReminders => _medicationReminders;
  Map<String, HabitStreak> get habitStreaks => _habitStreaks;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Today's activities
  List<DailyActivity> get todayActivities {
    final today = DateTime.now();
    return _dailyActivities.where((activity) =>
        activity.date.year == today.year &&
        activity.date.month == today.month &&
        activity.date.day == today.day).toList();
  }

  // Active medication reminders
  List<MedicationReminder> get activeReminders =>
      _medicationReminders.where((reminder) => reminder.isActive).toList();

  NotificationsProvider() {
    tz.initializeTimeZones();
    _initializeNotifications();
    _loadDefaultActivities();
  }

  Future<void> _initializeNotifications() async {
    try {
      // Initialize local notifications
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          );

      const InitializationSettings settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        settings,
        onDidReceiveNotificationResponse: _onNotificationTap,
      );

      // Request permissions
      await _requestPermissions();

      // Initialize Firebase Messaging
      await _initializeFirebaseMessaging();

    } catch (e) {
      print('Error initializing notifications: $e');
    }
  }

  Future<void> _requestPermissions() async {
    // Request notification permissions
    final status = await Permission.notification.request();
    _notificationsEnabled = status.isGranted;

    // Android specific permissions
    if (true) { // TODO: Add platform check when context is available
      final androidStatus = await Permission.scheduleExactAlarm.request();
      if (!androidStatus.isGranted) {
        print('Exact alarm permission not granted');
      }
    }

    notifyListeners();
  }

  Future<void> _initializeFirebaseMessaging() async {
    // Request permission for FCM
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // Get FCM token
      String? token = await _firebaseMessaging.getToken();
      print('FCM Token: $token');

      // Listen for messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    // Show local notification for foreground messages
    _showLocalNotification(
      title: message.notification?.title ?? 'Health Reminder',
      body: message.notification?.body ?? 'You have a health reminder',
      payload: jsonEncode(message.data),
    );
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    // Handle when user taps on notification
    print('Message opened: ${message.data}');
  }

  void _onNotificationTap(NotificationResponse response) {
    // Handle notification tap
    if (response.payload != null) {
      final data = jsonDecode(response.payload!);
      print('Notification tapped: $data');
    }
  }

  Future<void> _loadDefaultActivities() async {
    // Create default daily activities if none exist
    final prefs = await SharedPreferences.getInstance();
    final activitiesLoaded = prefs.getBool('activities_loaded') ?? false;

    if (!activitiesLoaded) {
      _dailyActivities = [
        DailyActivity(
          id: 'water_${DateTime.now().millisecondsSinceEpoch}',
          userId: 'default',
          type: 'water',
          title: 'Drink Water',
          description: 'Stay hydrated throughout the day',
          targetValue: 8, // 8 glasses
          currentValue: 0,
          date: DateTime.now(),
          isCompleted: false,
        ),
        DailyActivity(
          id: 'exercise_${DateTime.now().millisecondsSinceEpoch + 1}',
          userId: 'default',
          type: 'exercise',
          title: 'Exercise',
          description: '30 minutes of physical activity',
          targetValue: 30, // minutes
          currentValue: 0,
          date: DateTime.now(),
          isCompleted: false,
        ),
        DailyActivity(
          id: 'sleep_${DateTime.now().millisecondsSinceEpoch + 2}',
          userId: 'default',
          type: 'sleep',
          title: 'Sleep',
          description: 'Get adequate rest',
          targetValue: 8, // hours
          currentValue: 0,
          date: DateTime.now(),
          isCompleted: false,
        ),
        DailyActivity(
          id: 'meditation_${DateTime.now().millisecondsSinceEpoch + 3}',
          userId: 'default',
          type: 'meditation',
          title: 'Meditation',
          description: 'Practice mindfulness',
          targetValue: 10, // minutes
          currentValue: 0,
          date: DateTime.now(),
          isCompleted: false,
        ),
      ];

      await prefs.setBool('activities_loaded', true);
      notifyListeners();
    }
  }

  // Daily Activities Management
  Future<void> updateActivityProgress(String activityId, int newValue) async {
    final activityIndex = _dailyActivities.indexWhere((a) => a.id == activityId);
    if (activityIndex != -1) {
      final activity = _dailyActivities[activityIndex];
      final updatedActivity = DailyActivity(
        id: activity.id,
        userId: activity.userId,
        type: activity.type,
        title: activity.title,
        description: activity.description,
        targetValue: activity.targetValue,
        currentValue: newValue.clamp(0, activity.targetValue),
        date: activity.date,
        isCompleted: newValue >= activity.targetValue,
      );

      _dailyActivities[activityIndex] = updatedActivity;

      // Update habit streak if completed
      if (updatedActivity.isCompleted) {
        await _updateHabitStreak(activity.type);
      }

      notifyListeners();

      // Save to local storage
      await _saveActivitiesToStorage();
    }
  }

  Future<void> addCustomActivity({
    required String userId,
    required String type,
    required String title,
    required String description,
    required int targetValue,
  }) async {
    final activity = DailyActivity(
      id: '${type}_${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      type: type,
      title: title,
      description: description,
      targetValue: targetValue,
      currentValue: 0,
      date: DateTime.now(),
      isCompleted: false,
    );

    _dailyActivities.add(activity);
    notifyListeners();

    await _saveActivitiesToStorage();
  }

  Future<void> _updateHabitStreak(String habitType) async {
    final habitId = habitType;
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));

    HabitStreak streak = _habitStreaks[habitId] ?? HabitStreak(
      habitId: habitId,
      currentStreak: 0,
      longestStreak: 0,
      lastCompleted: yesterday,
      totalCompletions: 0,
    );

    // Check if this is consecutive day
    final isConsecutive = streak.lastCompleted.year == yesterday.year &&
                         streak.lastCompleted.month == yesterday.month &&
                         streak.lastCompleted.day == yesterday.day;

    if (isConsecutive) {
      streak = HabitStreak(
        habitId: habitId,
        currentStreak: streak.currentStreak + 1,
        longestStreak: streak.currentStreak + 1 > streak.longestStreak
            ? streak.currentStreak + 1
            : streak.longestStreak,
        lastCompleted: today,
        totalCompletions: streak.totalCompletions + 1,
      );
    } else {
      streak = HabitStreak(
        habitId: habitId,
        currentStreak: 1,
        longestStreak: streak.longestStreak,
        lastCompleted: today,
        totalCompletions: streak.totalCompletions + 1,
      );
    }

    _habitStreaks[habitId] = streak;
    await _saveStreaksToStorage();
  }

  // Medication Reminders
  Future<bool> addMedicationReminder({
    required String userId,
    required String medicationName,
    required String dosage,
    required List<TimeOfDay> reminderTimes,
    required DateTime startDate,
    DateTime? endDate,
    required String notes,
  }) async {
    try {
      final reminder = MedicationReminder(
        id: 'med_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        medicationName: medicationName,
        dosage: dosage,
        reminderTimes: reminderTimes,
        startDate: startDate,
        endDate: endDate,
        isActive: true,
        notes: notes,
      );

      _medicationReminders.add(reminder);
      notifyListeners();

      await _saveRemindersToStorage();
      await _scheduleMedicationNotifications(reminder);

      return true;
    } catch (e) {
      _errorMessage = 'Failed to add medication reminder: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> _scheduleMedicationNotifications(MedicationReminder reminder) async {
    if (!reminder.isActive) return;

    for (final time in reminder.reminderTimes) {
      await _scheduleNotification(
        id: reminder.id.hashCode + time.hashCode,
        title: 'Medication Reminder',
        body: 'Time to take ${reminder.medicationName} (${reminder.dosage})',
        scheduledTime: _nextInstanceOfTime(time),
      );
    }
  }

  DateTime _nextInstanceOfTime(TimeOfDay time) {
    final now = DateTime.now();
    final scheduledTime = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    return scheduledTime.isBefore(now)
        ? scheduledTime.add(const Duration(days: 1))
        : scheduledTime;
  }

  // Notification Management
  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) async {
    if (!_notificationsEnabled) return;

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'health_channel',
      'Health Reminders',
      channelDescription: 'Daily health and medication reminders',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails();

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(scheduledTime, tz.local),
      details,
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'health_channel',
      'Health Reminders',
      channelDescription: 'Daily health and medication reminders',
      importance: Importance.high,
      priority: Priority.high,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000, // Unique ID
      title,
      body,
      details,
      payload: payload,
    );
  }

  // Daily reminders setup
  Future<void> setupDailyReminders() async {
    if (!_notificationsEnabled) return;

    // Water reminder every 2 hours
    for (int hour = 8; hour <= 20; hour += 2) {
      await _scheduleNotification(
        id: 1000 + hour,
        title: '💧 Stay Hydrated',
        body: 'Time to drink a glass of water!',
        scheduledTime: _nextInstanceOfTime(TimeOfDay(hour: hour, minute: 0)),
      );
    }

    // Exercise reminder
    await _scheduleNotification(
      id: 2000,
      title: '🏃‍♂️ Time to Move',
      body: 'Let\'s do some exercise today!',
      scheduledTime: _nextInstanceOfTime(const TimeOfDay(hour: 18, minute: 0)),
    );

    // Sleep reminder
    await _scheduleNotification(
      id: 3000,
      title: '😴 Sleep Time',
      body: 'Time to wind down and get some rest',
      scheduledTime: _nextInstanceOfTime(const TimeOfDay(hour: 22, minute: 0)),
    );
  }

  // Storage methods
  Future<void> _saveActivitiesToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final activitiesJson = _dailyActivities.map((a) => a.toJson()).toList();
    await prefs.setString('daily_activities', jsonEncode(activitiesJson));
  }

  Future<void> _saveRemindersToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final remindersJson = _medicationReminders.map((r) => r.toJson()).toList();
    await prefs.setString('medication_reminders', jsonEncode(remindersJson));
  }

  Future<void> _saveStreaksToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final streaksJson = _habitStreaks.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString('habit_streaks', jsonEncode(streaksJson));
  }

  // Load data from storage
  Future<void> loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();

    // Load activities
    final activitiesString = prefs.getString('daily_activities');
    if (activitiesString != null) {
      final activitiesJson = jsonDecode(activitiesString) as List;
      _dailyActivities = activitiesJson.map((a) => DailyActivity.fromJson(a)).toList();
    }

    // Load reminders
    final remindersString = prefs.getString('medication_reminders');
    if (remindersString != null) {
      final remindersJson = jsonDecode(remindersString) as List;
      _medicationReminders = remindersJson.map((r) => MedicationReminder.fromJson(r)).toList();
    }

    // Load streaks
    final streaksString = prefs.getString('habit_streaks');
    if (streaksString != null) {
      final streaksJson = jsonDecode(streaksString) as Map<String, dynamic>;
      _habitStreaks = streaksJson.map((k, v) => MapEntry(k, HabitStreak.fromJson(v)));
    }

    notifyListeners();
  }

  // Get daily progress summary
  Map<String, dynamic> getDailyProgress() {
    final activities = todayActivities;
    final completed = activities.where((a) => a.isCompleted).length;
    final total = activities.length;

    return {
      'completed': completed,
      'total': total,
      'percentage': total > 0 ? (completed / total) * 100 : 0,
      'activities': activities,
    };
  }

  // Clear error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Toggle notifications
  Future<void> toggleNotifications(bool enabled) async {
    _notificationsEnabled = enabled;
    if (!enabled) {
      await _localNotifications.cancelAll();
    } else {
      await setupDailyReminders();
      // Reschedule medication reminders
      for (final reminder in activeReminders) {
        await _scheduleMedicationNotifications(reminder);
      }
    }
    notifyListeners();
  }
}
