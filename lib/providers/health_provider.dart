import 'package:flutter/material.dart';

class HealthProvider with ChangeNotifier {
  // Health metrics
  double _steps = 0;
  double _calories = 0;
  double _heartRate = 0;
  double _weight = 0;
  int _sleepHours = 0;

  // Getters
  double get steps => _steps;
  double get calories => _calories;
  double get heartRate => _heartRate;
  double get weight => _weight;
  int get sleepHours => _sleepHours;

  // Setters
  void setSteps(double value) {
    _steps = value;
    notifyListeners();
  }

  void setCalories(double value) {
    _calories = value;
    notifyListeners();
  }

  void setHeartRate(double value) {
    _heartRate = value;
    notifyListeners();
  }

  void setWeight(double value) {
    _weight = value;
    notifyListeners();
  }

  void setSleepHours(int value) {
    _sleepHours = value;
    notifyListeners();
  }

  // Load health data from storage/API
  Future<void> loadHealthData() async {
    // Implement data loading logic
    // For now, set some default values
    _steps = 5000;
    _calories = 200;
    _heartRate = 72;
    _weight = 70;
    _sleepHours = 8;
    notifyListeners();
  }

  // Save health data
  Future<void> saveHealthData() async {
    // Implement save logic
    notifyListeners();
  }

  // Get all health metrics as a map
  Map<String, dynamic> getHealthMetrics() {
    return {
      'steps': _steps,
      'calories': _calories,
      'heartRate': _heartRate,
      'weight': _weight,
      'sleepHours': _sleepHours,
    };
  }

  // Reset daily data
  void resetDailyData() {
    _steps = 0;
    _calories = 0;
    notifyListeners();
  }
}
