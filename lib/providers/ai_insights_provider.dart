import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:health/providers/health_provider.dart';
import 'package:health/providers/notifications_provider.dart';
import 'package:health/providers/user_provider.dart';

enum HealthRiskLevel { low, moderate, high, critical }

enum InsightCategory {
  nutrition,
  exercise,
  sleep,
  mentalHealth,
  preventiveCare,
  chronicConditions,
  lifestyle
}

class HealthInsight {
  final String id;
  final String title;
  final String description;
  final String category;
  final HealthRiskLevel riskLevel;
  final DateTime generatedAt;
  final Map<String, dynamic> metadata;
  final List<String> recommendations;
  final double confidence;

  HealthInsight({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.riskLevel,
    required this.generatedAt,
    required this.metadata,
    required this.recommendations,
    required this.confidence,
  });

  factory HealthInsight.fromJson(Map<String, dynamic> json) {
    return HealthInsight(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      category: json['category'],
      riskLevel: HealthRiskLevel.values[json['riskLevel']],
      generatedAt: DateTime.parse(json['generatedAt']),
      metadata: json['metadata'] ?? {},
      recommendations: List<String>.from(json['recommendations'] ?? []),
      confidence: json['confidence'] ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'riskLevel': riskLevel.index,
      'generatedAt': generatedAt.toIso8601String(),
      'metadata': metadata,
      'recommendations': recommendations,
      'confidence': confidence,
    };
  }

  Color get riskColor {
    switch (riskLevel) {
      case HealthRiskLevel.low:
        return Colors.green;
      case HealthRiskLevel.moderate:
        return Colors.orange;
      case HealthRiskLevel.high:
        return Colors.red;
      case HealthRiskLevel.critical:
        return Colors.red.shade900;
    }
  }

  IconData get riskIcon {
    switch (riskLevel) {
      case HealthRiskLevel.low:
        return Icons.check_circle;
      case HealthRiskLevel.moderate:
        return Icons.warning;
      case HealthRiskLevel.high:
        return Icons.error;
      case HealthRiskLevel.critical:
        return Icons.dangerous;
    }
  }
}

class HealthScore {
  final double overallScore;
  final double physicalScore;
  final double mentalScore;
  final double preventiveScore;
  final Map<String, double> categoryScores;
  final DateTime calculatedAt;

  HealthScore({
    required this.overallScore,
    required this.physicalScore,
    required this.mentalScore,
    required this.preventiveScore,
    required this.categoryScores,
    required this.calculatedAt,
  });
}

class PredictiveInsight {
  final String type;
  final String prediction;
  final double probability;
  final DateTime timeFrame;
  final List<String> preventiveActions;

  PredictiveInsight({
    required this.type,
    required this.prediction,
    required this.probability,
    required this.timeFrame,
    required this.preventiveActions,
  });
}

class AIInsightsProvider with ChangeNotifier {
  final HealthProvider _healthProvider;
  final UserProvider _userProvider;
  final NotificationsProvider _notificationsProvider;

  List<HealthInsight> _insights = [];
  HealthScore? _currentHealthScore;
  List<PredictiveInsight> _predictions = [];
  bool _isAnalyzing = false;
  Map<String, dynamic> _healthTrends = {};

  // Getters
  List<HealthInsight> get insights => _insights;
  HealthScore? get currentHealthScore => _currentHealthScore;
  List<PredictiveInsight> get predictions => _predictions;
  bool get isAnalyzing => _isAnalyzing;
  Map<String, dynamic> get healthTrends => _healthTrends;

  // Filtered insights
  List<HealthInsight> getInsightsByCategory(String category) {
    return _insights.where((insight) => insight.category == category).toList();
  }

  List<HealthInsight> getHighRiskInsights() {
    return _insights.where((insight) =>
        insight.riskLevel == HealthRiskLevel.high ||
        insight.riskLevel == HealthRiskLevel.critical).toList();
  }

  AIInsightsProvider(this._healthProvider, this._userProvider, this._notificationsProvider) {
    _initializeAI();
  }

  Future<void> _initializeAI() async {
    await _loadHistoricalData();
    await _generateInitialInsights();
    await _calculateHealthScore();
  }

  Future<void> _loadHistoricalData() async {
    // Load historical health data from Firebase
    // This would include past health metrics, activities, etc.
    try {
      // TODO: Implement historical data loading
      print('Loading historical health data...');
    } catch (e) {
      print('Error loading historical data: $e');
    }
  }

  // Health Score Calculation
  Future<void> calculateHealthScore() async {
    await _calculateHealthScore();
    notifyListeners();
  }

  Future<void> _calculateHealthScore() async {
    _isAnalyzing = true;
    notifyListeners();

    try {
      // Gather all health metrics
      final user = _userProvider.userProfile;
      final healthData = _healthProvider.getHealthMetrics();
      final activities = _notificationsProvider.todayActivities;
      final completedActivities = activities.where((a) => a.isCompleted).length;
      final totalActivities = activities.length;

      // Physical Health Score (40% weight)
      double physicalScore = 0;
      if (healthData.isNotEmpty) {
        final steps = healthData['steps'] ?? 0;
        final heartRate = healthData['heartRate'] ?? 0;
        final sleep = healthData['sleepHours'] ?? 0;

        // Steps score (0-100)
        final stepsScore = min((steps / 10000.0) * 100, 100.0);
        // Heart rate score (60-100 bpm is ideal)
        final heartRateScore = heartRate >= 60 && heartRate <= 100 ? 100.0 : 50.0;
        // Sleep score (7-9 hours is ideal)
        final sleepScore = sleep >= 7 && sleep <= 9 ? 100.0 : (sleep >= 5 ? 70.0 : 30.0);

        physicalScore = (stepsScore * 0.4 + heartRateScore * 0.3 + sleepScore * 0.3);
      }

      // Activity Score (30% weight)
      final activityScore = totalActivities > 0 ? (completedActivities / totalActivities) * 100 : 0;

      // Preventive Care Score (20% weight)
      double preventiveScore = 0;
      if (user != null) {
        int preventiveFactors = 0;
        if (user.dateOfBirth != null) preventiveFactors++;
        if (user.bloodGroup != null) preventiveFactors++;
        if (user.height != null && user.weight != null) preventiveFactors++;
        if (user.allergies != null && user.allergies!.isNotEmpty) preventiveFactors++;
        preventiveScore = (preventiveFactors / 4.0) * 100;
      }

      // Mental Health Score (10% weight)
      final meditationActivities = activities.where((a) => a.type == 'meditation').toList();
      final meditationScore = (meditationActivities.isNotEmpty &&
          meditationActivities.any((a) => a.isCompleted) ? 100.0 : 30.0);

      // Calculate category scores
      final categoryScores = <String, double>{
        'physical': physicalScore,
        'activity': activityScore.toDouble(),
        'preventive': preventiveScore,
        'mental': meditationScore,
      };

      // Overall score (weighted average)
      final overallScore = (physicalScore * 0.4) +
                          (activityScore * 0.3) +
                          (preventiveScore * 0.2) +
                          (meditationScore * 0.1);

      _currentHealthScore = HealthScore(
        overallScore: overallScore.clamp(0, 100),
        physicalScore: physicalScore,
        mentalScore: meditationScore,
        preventiveScore: preventiveScore,
        categoryScores: categoryScores,
        calculatedAt: DateTime.now(),
      );

    } catch (e) {
      print('Error calculating health score: $e');
    }

    _isAnalyzing = false;
    notifyListeners();
  }

  // AI-Powered Insights Generation
  Future<void> generateInsights() async {
    await _generateInsights();
    notifyListeners();
  }

  Future<void> _generateInitialInsights() async {
    await _generateInsights();
  }

  Future<void> _generateInsights() async {
    _isAnalyzing = true;
    notifyListeners();

    try {
      final user = _userProvider.userProfile;
      final healthData = _healthProvider.getHealthMetrics();
      final activities = _notificationsProvider.todayActivities;
      final insights = <HealthInsight>[];

      // Sleep Analysis Insight
      if (healthData['sleepHours'] != null) {
        final sleepHours = healthData['sleepHours'] as double;
        if (sleepHours < 6) {
          insights.add(HealthInsight(
            id: 'sleep_low_${DateTime.now().millisecondsSinceEpoch}',
            title: 'Inadequate Sleep Detected',
            description: 'You slept only ${sleepHours.toStringAsFixed(1)} hours last night. Adults need 7-9 hours of sleep.',
            category: 'sleep',
            riskLevel: HealthRiskLevel.high,
            generatedAt: DateTime.now(),
            metadata: {'sleepHours': sleepHours},
            recommendations: [
              'Aim for 7-9 hours of sleep per night',
              'Maintain a consistent sleep schedule',
              'Create a relaxing bedtime routine',
              'Avoid screens 1 hour before bedtime'
            ],
            confidence: 0.85,
          ));
        } else if (sleepHours >= 7 && sleepHours <= 9) {
          insights.add(HealthInsight(
            id: 'sleep_good_${DateTime.now().millisecondsSinceEpoch}',
            title: 'Excellent Sleep Pattern',
            description: 'Your sleep duration of ${sleepHours.toStringAsFixed(1)} hours is optimal for health.',
            category: 'sleep',
            riskLevel: HealthRiskLevel.low,
            generatedAt: DateTime.now(),
            metadata: {'sleepHours': sleepHours},
            recommendations: [
              'Keep maintaining this healthy sleep schedule',
              'Consider tracking sleep quality metrics'
            ],
            confidence: 0.90,
          ));
        }
      }

      // Exercise Analysis Insight
      final exerciseActivities = activities.where((a) => a.type == 'exercise').toList();
      if (exerciseActivities.isNotEmpty) {
        final completedExercises = exerciseActivities.where((a) => a.isCompleted).length;
        if (completedExercises == 0) {
          insights.add(HealthInsight(
            id: 'exercise_missed_${DateTime.now().millisecondsSinceEpoch}',
            title: 'Exercise Goal Not Met',
            description: 'You haven\'t completed your exercise goal today. Regular physical activity is crucial for health.',
            category: 'exercise',
            riskLevel: HealthRiskLevel.moderate,
            generatedAt: DateTime.now(),
            metadata: {'completedExercises': completedExercises},
            recommendations: [
              'Try a 20-minute walk or home workout',
              'Schedule exercise at the same time daily',
              'Find an exercise buddy for motivation',
              'Start with activities you enjoy'
            ],
            confidence: 0.75,
          ));
        }
      }

      // Water Intake Analysis
      final waterActivities = activities.where((a) => a.type == 'water').toList();
      if (waterActivities.isNotEmpty) {
        final waterActivity = waterActivities.first;
        final waterProgress = waterActivity.progress;
        if (waterProgress < 0.5) {
          insights.add(HealthInsight(
            id: 'hydration_low_${DateTime.now().millisecondsSinceEpoch}',
            title: 'Low Hydration Alert',
            description: 'You\'ve only consumed ${(waterProgress * 100).toStringAsFixed(0)}% of your daily water goal.',
            category: 'nutrition',
            riskLevel: HealthRiskLevel.moderate,
            generatedAt: DateTime.now(),
            metadata: {'waterProgress': waterProgress},
            recommendations: [
              'Drink a glass of water right now',
              'Set phone reminders for water breaks',
              'Carry a reusable water bottle',
              'Eat water-rich foods like fruits'
            ],
            confidence: 0.80,
          ));
        }
      }

      // BMI Analysis (if height and weight available)
      if (user?.height != null && user?.weight != null) {
        final height = user!.height! / 100; // Convert to meters
        final weight = user.weight!;
        final bmi = weight / (height * height);

        String bmiCategory;
        HealthRiskLevel riskLevel;
        List<String> recommendations;

        if (bmi < 18.5) {
          bmiCategory = 'Underweight';
          riskLevel = HealthRiskLevel.moderate;
          recommendations = [
            'Consult a healthcare provider',
            'Focus on nutrient-dense foods',
            'Consider strength training',
            'Monitor weight changes'
          ];
        } else if (bmi >= 18.5 && bmi < 25) {
          bmiCategory = 'Normal weight';
          riskLevel = HealthRiskLevel.low;
          recommendations = [
            'Maintain your healthy weight',
            'Continue balanced nutrition',
            'Keep up regular exercise'
          ];
        } else if (bmi >= 25 && bmi < 30) {
          bmiCategory = 'Overweight';
          riskLevel = HealthRiskLevel.moderate;
          recommendations = [
            'Focus on portion control',
            'Increase physical activity',
            'Consider consulting a nutritionist',
            'Track calorie intake'
          ];
        } else {
          bmiCategory = 'Obese';
          riskLevel = HealthRiskLevel.high;
          recommendations = [
            'Consult healthcare provider immediately',
            'Develop weight management plan',
            'Consider professional medical advice',
            'Focus on sustainable lifestyle changes'
          ];
        }

        insights.add(HealthInsight(
          id: 'bmi_analysis_${DateTime.now().millisecondsSinceEpoch}',
          title: 'BMI Analysis: $bmiCategory',
          description: 'Your BMI is ${bmi.toStringAsFixed(1)} (${bmiCategory.toLowerCase()}).',
          category: 'preventiveCare',
          riskLevel: riskLevel,
          generatedAt: DateTime.now(),
          metadata: {'bmi': bmi, 'category': bmiCategory},
          recommendations: recommendations,
          confidence: 0.95,
        ));
      }

      // Heart Rate Analysis
      if (healthData['heartRate'] != null) {
        final heartRate = healthData['heartRate'] as double;
        if (heartRate > 100) {
          insights.add(HealthInsight(
            id: 'heartrate_high_${DateTime.now().millisecondsSinceEpoch}',
            title: 'Elevated Heart Rate',
            description: 'Your resting heart rate of ${heartRate.toStringAsFixed(0)} bpm is higher than normal.',
            category: 'preventiveCare',
            riskLevel: HealthRiskLevel.moderate,
            generatedAt: DateTime.now(),
            metadata: {'heartRate': heartRate},
            recommendations: [
              'Consult a healthcare provider',
              'Monitor blood pressure',
              'Reduce stress and caffeine intake',
              'Ensure adequate rest'
            ],
            confidence: 0.70,
          ));
        }
      }

      // Activity Streaks Analysis
      final streaks = _notificationsProvider.habitStreaks;
      if (streaks.isNotEmpty) {
        final topStreak = streaks.values.reduce((a, b) =>
            a.currentStreak > b.currentStreak ? a : b);

        if (topStreak.currentStreak >= 7) {
          insights.add(HealthInsight(
            id: 'streak_achievement_${DateTime.now().millisecondsSinceEpoch}',
            title: 'Habit Streak Achievement!',
            description: 'Congratulations! You\'ve maintained a ${topStreak.currentStreak}-day streak for ${topStreak.habitId}.',
            category: 'lifestyle',
            riskLevel: HealthRiskLevel.low,
            generatedAt: DateTime.now(),
            metadata: {'streak': topStreak.currentStreak, 'habit': topStreak.habitId},
            recommendations: [
              'Keep up the excellent work!',
              'Consider adding another healthy habit',
              'Share your success with others for motivation'
            ],
            confidence: 1.0,
          ));
        }
      }

      _insights = insights;

    } catch (e) {
      print('Error generating insights: $e');
    }

    _isAnalyzing = false;
    notifyListeners();
  }

  // Predictive Analytics
  Future<void> generatePredictions() async {
    await _generatePredictions();
    notifyListeners();
  }

  Future<void> _generatePredictions() async {
    try {
      final predictions = <PredictiveInsight>[];

      // Weight trend prediction (simplified)
      final healthData = _healthProvider.getHealthMetrics();
      if (healthData['weight'] != null) {
        final currentWeight = healthData['weight'] as double;
        final targetWeight = 68.0; // Example target
        final weightDifference = targetWeight - currentWeight;

        if (weightDifference > 0) {
          predictions.add(PredictiveInsight(
            type: 'weight',
            prediction: 'If current trends continue, you may reach target weight in ${(weightDifference / 0.5).round()} weeks.',
            probability: 0.75,
            timeFrame: DateTime.now().add(const Duration(days: 30)),
            preventiveActions: [
              'Maintain current exercise routine',
              'Continue healthy eating habits',
              'Track progress weekly',
              'Adjust goals if needed'
            ],
          ));
        }
      }

      // Sleep quality prediction
      if (healthData['sleepHours'] != null) {
        final avgSleep = healthData['sleepHours'] as double;
        if (avgSleep < 7) {
          predictions.add(PredictiveInsight(
            type: 'sleep',
            prediction: 'Continued inadequate sleep may impact energy levels and cognitive function.',
            probability: 0.80,
            timeFrame: DateTime.now().add(const Duration(days: 7)),
            preventiveActions: [
              'Establish consistent sleep schedule',
              'Create better sleep environment',
              'Reduce screen time before bed',
              'Consider sleep tracking'
            ],
          ));
        }
      }

      _predictions = predictions;

    } catch (e) {
      print('Error generating predictions: $e');
    }
  }

  // Trend Analysis
  Future<void> analyzeTrends() async {
    await _analyzeTrends();
    notifyListeners();
  }

  Future<void> _analyzeTrends() async {
    try {
      // Analyze health metrics trends over time
      final trends = <String, dynamic>{};

      // This would typically analyze historical data
      // For now, we'll create mock trend analysis

      trends['weight'] = {
        'trend': 'stable',
        'change': 0.0,
        'period': '30 days',
        'insight': 'Weight has remained stable over the past month.'
      };

      trends['activity'] = {
        'trend': 'improving',
        'change': 15.0,
        'period': '7 days',
        'insight': 'Activity levels have improved by 15% this week.'
      };

      trends['sleep'] = {
        'trend': 'declining',
        'change': -0.5,
        'period': '7 days',
        'insight': 'Sleep duration has decreased by 0.5 hours this week.'
      };

      _healthTrends = trends;

    } catch (e) {
      print('Error analyzing trends: $e');
    }
  }

  // Personalized Recommendations
  List<String> getPersonalizedRecommendations() {
    final recommendations = <String>[];
    final user = _userProvider.userProfile;
    final healthScore = _currentHealthScore;

    if (healthScore != null) {
      if (healthScore.physicalScore < 60) {
        recommendations.add('Focus on improving physical health metrics');
        recommendations.add('Consider consulting a healthcare provider for personalized exercise plans');
      }

      if (healthScore.mentalScore < 50) {
        recommendations.add('Incorporate daily meditation or mindfulness practices');
        recommendations.add('Consider stress management techniques');
      }

      if (healthScore.preventiveScore < 70) {
        recommendations.add('Complete your health profile with missing information');
        recommendations.add('Schedule regular health check-ups');
      }
    }

    if (user?.allergies?.isEmpty ?? true) {
      recommendations.add('Update your allergy information for better emergency care');
    }

    return recommendations;
  }

  // Health Risk Assessment
  HealthRiskLevel assessOverallRisk() {
    if (_currentHealthScore == null) return HealthRiskLevel.moderate;

    final score = _currentHealthScore!.overallScore;
    final highRiskInsights = getHighRiskInsights();

    if (score >= 80 && highRiskInsights.isEmpty) {
      return HealthRiskLevel.low;
    } else if (score >= 60 && highRiskInsights.length <= 1) {
      return HealthRiskLevel.moderate;
    } else if (score >= 40 || highRiskInsights.length <= 2) {
      return HealthRiskLevel.high;
    } else {
      return HealthRiskLevel.critical;
    }
  }

  // Export health data for sharing
  Future<Map<String, dynamic>> exportHealthData() async {
    return {
      'healthScore': _currentHealthScore?.toJson(),
      'insights': _insights.map((i) => i.toJson()).toList(),
      'predictions': _predictions.map((p) => {
        'type': p.type,
        'prediction': p.prediction,
        'probability': p.probability,
        'timeFrame': p.timeFrame.toIso8601String(),
        'preventiveActions': p.preventiveActions,
      }).toList(),
      'trends': _healthTrends,
      'exportedAt': DateTime.now().toIso8601String(),
    };
  }

  // Machine Learning-based predictions (simplified)
  Future<double> predictHealthScoreTrend(int days) async {
    // This would use ML algorithms to predict future health scores
    // For now, return a simple trend-based prediction

    if (_currentHealthScore == null) return 0.0;

    final currentScore = _currentHealthScore!.overallScore;
    final trend = _healthTrends['activity']?['change'] ?? 0.0;

    // Simple linear prediction
    return (currentScore + (trend * days / 7)).clamp(0, 100);
  }

  // Clear all data
  void clearInsights() {
    _insights.clear();
    _currentHealthScore = null;
    _predictions.clear();
    _healthTrends.clear();
    notifyListeners();
  }
}

// Extension for HealthScore JSON serialization
extension HealthScoreJson on HealthScore {
  Map<String, dynamic> toJson() {
    return {
      'overallScore': overallScore,
      'physicalScore': physicalScore,
      'mentalScore': mentalScore,
      'preventiveScore': preventiveScore,
      'categoryScores': categoryScores,
      'calculatedAt': calculatedAt.toIso8601String(),
    };
  }
}
