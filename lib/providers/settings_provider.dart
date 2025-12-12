import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:health/providers/auth_provider.dart';
import 'package:health/providers/health_provider.dart';
import 'package:health/providers/notifications_provider.dart';
import 'package:health/providers/user_provider.dart';

enum ThemeMode { system, light, dark }
enum Language { english, hindi, bengali }
enum UnitSystem { metric, imperial }
enum NotificationFrequency { immediate, hourly, daily, weekly, off }

class AppSettings {
  final ThemeMode themeMode;
  final Language language;
  final UnitSystem unitSystem;
  final bool biometricEnabled;
  final bool autoBackupEnabled;
  final NotificationFrequency notificationFrequency;
  final bool crashReportingEnabled;
  final bool analyticsEnabled;
  final bool locationServicesEnabled;
  final Map<String, bool> notificationPreferences;
  final DateTime lastBackupDate;
  final String backupLocation;

  AppSettings({
    required this.themeMode,
    required this.language,
    required this.unitSystem,
    required this.biometricEnabled,
    required this.autoBackupEnabled,
    required this.notificationFrequency,
    required this.crashReportingEnabled,
    required this.analyticsEnabled,
    required this.locationServicesEnabled,
    required this.notificationPreferences,
    required this.lastBackupDate,
    required this.backupLocation,
  });

  factory AppSettings.defaultSettings() {
    return AppSettings(
      themeMode: ThemeMode.system,
      language: Language.english,
      unitSystem: UnitSystem.metric,
      biometricEnabled: false,
      autoBackupEnabled: true,
      notificationFrequency: NotificationFrequency.immediate,
      crashReportingEnabled: true,
      analyticsEnabled: false,
      locationServicesEnabled: true,
      notificationPreferences: {
        'emergency': true,
        'medication': true,
        'appointments': true,
        'health_tips': false,
        'daily_reminders': true,
        'weekly_reports': false,
      },
      lastBackupDate: DateTime.now().subtract(const Duration(days: 7)),
      backupLocation: 'local',
    );
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      themeMode: ThemeMode.values[json['themeMode'] ?? 0],
      language: Language.values[json['language'] ?? 0],
      unitSystem: UnitSystem.values[json['unitSystem'] ?? 0],
      biometricEnabled: json['biometricEnabled'] ?? false,
      autoBackupEnabled: json['autoBackupEnabled'] ?? true,
      notificationFrequency: NotificationFrequency.values[json['notificationFrequency'] ?? 0],
      crashReportingEnabled: json['crashReportingEnabled'] ?? true,
      analyticsEnabled: json['analyticsEnabled'] ?? false,
      locationServicesEnabled: json['locationServicesEnabled'] ?? true,
      notificationPreferences: Map<String, bool>.from(json['notificationPreferences'] ?? {}),
      lastBackupDate: DateTime.parse(json['lastBackupDate'] ?? DateTime.now().toIso8601String()),
      backupLocation: json['backupLocation'] ?? 'local',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': themeMode.index,
      'language': language.index,
      'unitSystem': unitSystem.index,
      'biometricEnabled': biometricEnabled,
      'autoBackupEnabled': autoBackupEnabled,
      'notificationFrequency': notificationFrequency.index,
      'crashReportingEnabled': crashReportingEnabled,
      'analyticsEnabled': analyticsEnabled,
      'locationServicesEnabled': locationServicesEnabled,
      'notificationPreferences': notificationPreferences,
      'lastBackupDate': lastBackupDate.toIso8601String(),
      'backupLocation': backupLocation,
    };
  }

  AppSettings copyWith({
    ThemeMode? themeMode,
    Language? language,
    UnitSystem? unitSystem,
    bool? biometricEnabled,
    bool? autoBackupEnabled,
    NotificationFrequency? notificationFrequency,
    bool? crashReportingEnabled,
    bool? analyticsEnabled,
    bool? locationServicesEnabled,
    Map<String, bool>? notificationPreferences,
    DateTime? lastBackupDate,
    String? backupLocation,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      unitSystem: unitSystem ?? this.unitSystem,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
      notificationFrequency: notificationFrequency ?? this.notificationFrequency,
      crashReportingEnabled: crashReportingEnabled ?? this.crashReportingEnabled,
      analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
      locationServicesEnabled: locationServicesEnabled ?? this.locationServicesEnabled,
      notificationPreferences: notificationPreferences ?? this.notificationPreferences,
      lastBackupDate: lastBackupDate ?? this.lastBackupDate,
      backupLocation: backupLocation ?? this.backupLocation,
    );
  }
}

class SettingsProvider with ChangeNotifier {
  final AuthProvider _authProvider;
  final HealthProvider _healthProvider;
  final UserProvider _userProvider;
  final NotificationsProvider _notificationsProvider;

  AppSettings _settings = AppSettings.defaultSettings();
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  AppSettings get settings => _settings;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Theme and appearance
  ThemeMode get themeMode => _settings.themeMode;
  Language get language => _settings.language;
  UnitSystem get unitSystem => _settings.unitSystem;

  // Security and privacy
  bool get biometricEnabled => _settings.biometricEnabled;
  bool get crashReportingEnabled => _settings.crashReportingEnabled;
  bool get analyticsEnabled => _settings.analyticsEnabled;

  // Services
  bool get autoBackupEnabled => _settings.autoBackupEnabled;
  bool get locationServicesEnabled => _settings.locationServicesEnabled;
  NotificationFrequency get notificationFrequency => _settings.notificationFrequency;

  // Notification preferences
  Map<String, bool> get notificationPreferences => _settings.notificationPreferences;

  SettingsProvider(
    this._authProvider,
    this._healthProvider,
    this._userProvider,
    this._notificationsProvider,
  ) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsString = prefs.getString('app_settings');

      if (settingsString != null) {
        final settingsJson = jsonDecode(settingsString);
        _settings = AppSettings.fromJson(settingsJson);
      } else {
        _settings = AppSettings.defaultSettings();
        await _saveSettings();
      }

      notifyListeners();
    } catch (e) {
      print('Error loading settings: $e');
      _settings = AppSettings.defaultSettings();
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = jsonEncode(_settings.toJson());
      await prefs.setString('app_settings', settingsJson);
    } catch (e) {
      print('Error saving settings: $e');
    }
  }

  // Update theme
  Future<void> updateTheme(ThemeMode themeMode) async {
    _settings = _settings.copyWith(themeMode: themeMode);
    await _saveSettings();
    notifyListeners();
  }

  // Update language
  Future<void> updateLanguage(Language language) async {
    _settings = _settings.copyWith(language: language);
    await _saveSettings();
    notifyListeners();
  }

  // Update unit system
  Future<void> updateUnitSystem(UnitSystem unitSystem) async {
    _settings = _settings.copyWith(unitSystem: unitSystem);
    await _saveSettings();
    notifyListeners();
  }

  // Update biometric setting
  Future<void> updateBiometric(bool enabled) async {
    _settings = _settings.copyWith(biometricEnabled: enabled);
    await _saveSettings();
    notifyListeners();
  }

  // Update auto backup
  Future<void> updateAutoBackup(bool enabled) async {
    _settings = _settings.copyWith(autoBackupEnabled: enabled);
    await _saveSettings();
    notifyListeners();
  }

  // Update notification frequency
  Future<void> updateNotificationFrequency(NotificationFrequency frequency) async {
    _settings = _settings.copyWith(notificationFrequency: frequency);
    await _notificationsProvider.toggleNotifications(frequency != NotificationFrequency.off);
    await _saveSettings();
    notifyListeners();
  }

  // Update crash reporting
  Future<void> updateCrashReporting(bool enabled) async {
    _settings = _settings.copyWith(crashReportingEnabled: enabled);
    await _saveSettings();
    notifyListeners();
  }

  // Update analytics
  Future<void> updateAnalytics(bool enabled) async {
    _settings = _settings.copyWith(analyticsEnabled: enabled);
    await _saveSettings();
    notifyListeners();
  }

  // Update location services
  Future<void> updateLocationServices(bool enabled) async {
    _settings = _settings.copyWith(locationServicesEnabled: enabled);
    await _saveSettings();
    notifyListeners();
  }

  // Update notification preference
  Future<void> updateNotificationPreference(String key, bool value) async {
    final updatedPreferences = Map<String, bool>.from(_settings.notificationPreferences);
    updatedPreferences[key] = value;
    _settings = _settings.copyWith(notificationPreferences: updatedPreferences);
    await _saveSettings();
    notifyListeners();
  }

  // Bulk update notification preferences
  Future<void> updateNotificationPreferences(Map<String, bool> preferences) async {
    _settings = _settings.copyWith(notificationPreferences: preferences);
    await _saveSettings();
    notifyListeners();
  }

  // Data management
  Future<Map<String, dynamic>> exportAllData() async {
    _isLoading = true;
    notifyListeners();

    try {
      final exportData = {
        'settings': _settings.toJson(),
        'userProfile': _userProvider.userProfile?.toJson(),
        'healthData': _healthProvider.getHealthMetrics(),
        'dailyActivities': [], // Would be loaded from storage
        'medicationReminders': [], // Would be loaded from storage
        'emergencyContacts': [], // Would be loaded from Firebase
        'medicalReports': [], // Would be loaded from Firebase
        'appointments': [], // Would be loaded from Firebase
        'exportedAt': DateTime.now().toIso8601String(),
        'appVersion': '1.0.0',
      };

      // Update last backup date
      _settings = _settings.copyWith(lastBackupDate: DateTime.now());
      await _saveSettings();

      _isLoading = false;
      notifyListeners();

      return exportData;
    } catch (e) {
      _errorMessage = 'Failed to export data: $e';
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<bool> importData(Map<String, dynamic> importData) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Import settings
      if (importData['settings'] != null) {
        final settingsJson = importData['settings'] as Map<String, dynamic>;
        final importedSettings = AppSettings.fromJson(settingsJson);
        _settings = importedSettings;
        await _saveSettings();
      }

      // Import would continue for other data types...
      // This is a simplified implementation

      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _errorMessage = 'Failed to import data: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Clear all app data
  Future<bool> clearAllData() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      // Clear provider data
      _healthProvider.resetDailyData();
      // _notificationsProvider.clearInsights(); // TODO: Implement clear method
      // Would also clear Firebase data in production

      // Reset to defaults
      _settings = AppSettings.defaultSettings();
      await _saveSettings();

      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _errorMessage = 'Failed to clear data: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Account management
  Future<bool> deleteAccount() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Delete user data from Firebase
      final userId = _authProvider.user?.uid;
      if (userId != null) {
        // Delete Firestore collections
        await _deleteUserCollections(userId);

        // Delete Firebase Auth account
        await _authProvider.user?.delete();

        // Clear local data
        await clearAllData();
      }

      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete account: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _deleteUserCollections(String userId) async {
    // Delete user collections from Firestore
    // This is a simplified implementation
    try {
      // Delete emergency contacts
      final emergencyQuery = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('emergency_contacts')
          .get();
      for (final doc in emergencyQuery.docs) {
        await doc.reference.delete();
      }

      // Delete medical records
      final recordsQuery = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('health_records')
          .get();
      for (final doc in recordsQuery.docs) {
        await doc.reference.delete();
      }

      // Delete user document
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .delete();

    } catch (e) {
      print('Error deleting user collections: $e');
    }
  }

  // Permission management
  Future<bool> requestPermission(Permission permission) async {
    final status = await permission.request();
    return status.isGranted;
  }

  Future<void> openAppSettings() async {
    await openAppSettings();
  }

  Future<void> openNotificationSettings() async {
    await openAppSettings(); // iOS opens notification settings
  }

  // Utility methods
  String getThemeModeName(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'System Default';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  String getLanguageName(Language language) {
    switch (language) {
      case Language.english:
        return 'English';
      case Language.hindi:
        return 'हिंदी';
      case Language.bengali:
        return 'বাংলা';
    }
  }

  String getUnitSystemName(UnitSystem system) {
    switch (system) {
      case UnitSystem.metric:
        return 'Metric (kg, cm)';
      case UnitSystem.imperial:
        return 'Imperial (lbs, ft)';
    }
  }

  String getNotificationFrequencyName(NotificationFrequency frequency) {
    switch (frequency) {
      case NotificationFrequency.immediate:
        return 'Immediate';
      case NotificationFrequency.hourly:
        return 'Hourly';
      case NotificationFrequency.daily:
        return 'Daily';
      case NotificationFrequency.weekly:
        return 'Weekly';
      case NotificationFrequency.off:
        return 'Off';
    }
  }

  // Clear error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Reset to defaults
  Future<void> resetToDefaults() async {
    _settings = AppSettings.defaultSettings();
    await _saveSettings();
    notifyListeners();
  }
}
