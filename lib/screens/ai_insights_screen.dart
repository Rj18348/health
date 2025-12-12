import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:health/providers/ai_insights_provider.dart';
import 'package:health/widgets/custom_button.dart';
import 'package:health/widgets/animated_widgets.dart';

class AIInsightsScreen extends StatefulWidget {
  const AIInsightsScreen({super.key});

  @override
  State<AIInsightsScreen> createState() => _AIInsightsScreenState();
}

class _AIInsightsScreenState extends State<AIInsightsScreen> {
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final insightsProvider = Provider.of<AIInsightsProvider>(context, listen: false);
    await insightsProvider.generateInsights();
    await insightsProvider.generatePredictions();
    await insightsProvider.analyzeTrends();
  }

  @override
  Widget build(BuildContext context) {
    final insightsProvider = Provider.of<AIInsightsProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Health Insights'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: insightsProvider.isAnalyzing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Analyzing your health data...'),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Health Score Overview
                  FadeInAnimation(
                    delay: const Duration(milliseconds: 200),
                    child: _buildHealthScoreCard(insightsProvider),
                  ),

                  const SizedBox(height: 24),

                  // Risk Assessment
                  SlideInAnimation(
                    delay: const Duration(milliseconds: 400),
                    beginOffset: const Offset(0, 0.2),
                    child: _buildRiskAssessmentCard(insightsProvider),
                  ),

                  const SizedBox(height: 24),

                  // Insights Section
                  FadeInAnimation(
                    delay: const Duration(milliseconds: 600),
                    child: _buildInsightsSection(insightsProvider),
                  ),

                  const SizedBox(height: 24),

                  // Predictions Section
                  SlideInAnimation(
                    delay: const Duration(milliseconds: 800),
                    beginOffset: const Offset(0, 0.2),
                    child: _buildPredictionsSection(insightsProvider),
                  ),

                  const SizedBox(height: 24),

                  // Trends Analysis
                  BounceAnimation(
                    delay: const Duration(milliseconds: 1000),
                    child: _buildTrendsSection(insightsProvider),
                  ),

                  const SizedBox(height: 24),

                  // Personalized Recommendations
                  FadeInAnimation(
                    delay: const Duration(milliseconds: 1200),
                    child: _buildRecommendationsSection(insightsProvider),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildHealthScoreCard(AIInsightsProvider provider) {
    final healthScore = provider.currentHealthScore;

    if (healthScore == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Health score calculation in progress...'),
        ),
      );
    }

    final score = healthScore.overallScore;
    final color = score >= 80 ? Colors.green :
                 score >= 60 ? Colors.orange : Colors.red;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Overall Health Score',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${score.toStringAsFixed(0)}/100',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: score / 100,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
            const SizedBox(height: 20),

            // Category Scores
            const Text(
              'Category Breakdown',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            _buildCategoryScore('Physical Health', healthScore.physicalScore, Colors.blue),
            const SizedBox(height: 8),
            _buildCategoryScore('Mental Health', healthScore.mentalScore, Colors.purple),
            const SizedBox(height: 8),
            _buildCategoryScore('Activity Level', healthScore.categoryScores['activity'] ?? 0, Colors.orange),
            const SizedBox(height: 8),
            _buildCategoryScore('Preventive Care', healthScore.preventiveScore, Colors.green),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryScore(String category, double score, Color color) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(category, style: const TextStyle(fontSize: 14)),
        ),
        Expanded(
          flex: 3,
          child: LinearProgressIndicator(
            value: score / 100,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 40,
          child: Text(
            '${score.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Widget _buildRiskAssessmentCard(AIInsightsProvider provider) {
    final riskLevel = provider.assessOverallRisk();
    final riskColor = provider.insights.isNotEmpty ? provider.insights.first.riskColor : Colors.green;
    final highRiskCount = provider.getHighRiskInsights().length;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  riskLevel == HealthRiskLevel.low ? Icons.check_circle :
                  riskLevel == HealthRiskLevel.moderate ? Icons.warning :
                  riskLevel == HealthRiskLevel.high ? Icons.error : Icons.dangerous,
                  color: riskColor,
                  size: 28,
                ),
                const SizedBox(width: 12),
                const Text(
                  'Health Risk Assessment',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Current Risk Level: ${riskLevel.toString().split('.').last.toUpperCase()}',
              style: TextStyle(
                fontSize: 16,
                color: riskColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              highRiskCount > 0
                  ? 'Found $highRiskCount high-priority health insights requiring attention.'
                  : 'Your health metrics look good! Keep up the healthy habits.',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightsSection(AIInsightsProvider provider) {
    final insights = provider.insights.take(5).toList(); // Show top 5 insights

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'AI Health Insights',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              '${insights.length} insights',
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (insights.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.lightbulb_outline, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  const Text(
                    'No insights available yet',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Complete more activities and health tracking for personalized insights.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          )
        else
          ...insights.map((insight) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(insight.riskIcon, color: insight.riskColor, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          insight.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: insight.riskColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          insight.category,
                          style: TextStyle(
                            fontSize: 10,
                            color: insight.riskColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    insight.description,
                    style: const TextStyle(fontSize: 14),
                  ),
                  if (insight.recommendations.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Recommendations:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...insight.recommendations.take(2).map((rec) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(fontSize: 12)),
                          Expanded(
                            child: Text(
                              rec,
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Confidence: ${(insight.confidence * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                      Text(
                        DateFormat('MMM d').format(insight.generatedAt),
                        style: const TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )),
      ],
    );
  }

  Widget _buildPredictionsSection(AIInsightsProvider provider) {
    final predictions = provider.predictions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Future Health Predictions',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        if (predictions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.trending_up, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  const Text(
                    'Predictions coming soon',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Continue tracking your health for predictive insights.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          )
        else
          ...predictions.map((prediction) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.trending_up, color: Colors.blue, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${prediction.type.toUpperCase()} Prediction',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${(prediction.probability * 100).toStringAsFixed(0)}% likely',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.blue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    prediction.prediction,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Preventive Actions:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...prediction.preventiveActions.take(2).map((action) => Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(fontSize: 12)),
                        Expanded(
                          child: Text(
                            action,
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          )),
      ],
    );
  }

  Widget _buildTrendsSection(AIInsightsProvider provider) {
    final trends = provider.healthTrends;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Health Trends Analysis',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        if (trends.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Trend analysis will be available with more health data.'),
            ),
          )
        else
          ...trends.entries.map((entry) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    entry.value['trend'] == 'improving' ? Icons.trending_up :
                    entry.value['trend'] == 'declining' ? Icons.trending_down :
                    Icons.trending_flat,
                    color: entry.value['trend'] == 'improving' ? Colors.green :
                           entry.value['trend'] == 'declining' ? Colors.red : Colors.grey,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.key.toUpperCase()} Trend',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          entry.value['insight'] ?? '',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Change: ${entry.value['change']} over ${entry.value['period']}',
                          style: const TextStyle(fontSize: 10, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )),
      ],
    );
  }

  Widget _buildRecommendationsSection(AIInsightsProvider provider) {
    final recommendations = provider.getPersonalizedRecommendations();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Personalized Recommendations',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        if (recommendations.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.thumb_up, size: 48, color: Colors.green),
                  const SizedBox(height: 8),
                  const Text(
                    'Great job!',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your health metrics are looking good. Keep up the excellent work!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Based on your health data, here are some personalized recommendations:',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  ...recommendations.map((rec) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lightbulb, size: 16, color: Colors.amber),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            rec,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
