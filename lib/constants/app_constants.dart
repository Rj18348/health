class AppConstants {
  // API URLs
  static const String baseUrl = 'https://api.healthapp.com';
  static const String authEndpoint = '/auth';
  static const String healthEndpoint = '/health';
  static const String reportsEndpoint = '/reports';

  // Firebase Collections
  static const String usersCollection = 'users';
  static const String healthDataCollection = 'health_data';
  static const String reportsCollection = 'reports';

  // App Colors
  static const int primaryColor = 0xFF2196F3;
  static const int secondaryColor = 0xFF4CAF50;

  // Health Metrics
  static const String steps = 'steps';
  static const String calories = 'calories';
  static const String heartRate = 'heart_rate';
  static const String bloodPressure = 'blood_pressure';
  static const String glucose = 'glucose';
  static const String weight = 'weight';
  static const String sleep = 'sleep';

  // Notification Types
  static const String medicineReminder = 'medicine_reminder';
  static const String checkupReminder = 'checkup_reminder';
  static const String emergencyAlert = 'emergency_alert';

  // App Strings
  static const String appName = 'Health';
  static const String welcomeMessage = 'Welcome to Health App';
  static const String loginPrompt = 'Please login to continue';
}
