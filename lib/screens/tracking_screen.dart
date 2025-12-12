import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:health/providers/health_provider.dart';
import 'package:health/widgets/custom_button.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  @override
  Widget build(BuildContext context) {
    final healthProvider = Provider.of<HealthProvider>(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Health Tracking'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Daily Logs'),
              Tab(text: 'Trends'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildDailyLogsTab(healthProvider),
            _buildTrendsTab(healthProvider),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showAddLogDialog(context),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _buildDailyLogsTab(HealthProvider healthProvider) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Today\'s Health Metrics',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: [
                _buildMetricCard(
                  'Steps',
                  '${healthProvider.steps.toInt()}',
                  Icons.directions_walk,
                  Colors.blue,
                ),
                _buildMetricCard(
                  'Calories',
                  '${healthProvider.calories.toInt()} kcal',
                  Icons.local_fire_department,
                  Colors.orange,
                ),
                _buildMetricCard(
                  'Heart Rate',
                  '${healthProvider.heartRate.toInt()} bpm',
                  Icons.favorite,
                  Colors.red,
                ),
                _buildMetricCard(
                  'Weight',
                  '${healthProvider.weight} kg',
                  Icons.monitor_weight,
                  Colors.green,
                ),
                _buildMetricCard(
                  'Sleep',
                  '${healthProvider.sleepHours} hours',
                  Icons.bedtime,
                  Colors.purple,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendsTab(HealthProvider healthProvider) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Health Trends (Last 7 Days)',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: [
                _buildTrendCard('Steps Trend', Icons.trending_up, Colors.blue),
                _buildTrendCard('Weight Trend', Icons.trending_down, Colors.green),
                _buildTrendCard('Heart Rate Trend', Icons.trending_flat, Colors.red),
                const SizedBox(height: 24),
                _buildWearableSyncCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Text(value),
        trailing: IconButton(
          icon: const Icon(Icons.edit),
          onPressed: () => _showEditMetricDialog(title),
        ),
      ),
    );
  }

  Widget _buildTrendCard(String title, IconData trendIcon, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(trendIcon, color: color, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 4),
                  const Text(
                    'View detailed chart',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.bar_chart),
              onPressed: () {
                // Navigate to detailed chart
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWearableSyncCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Icon(Icons.watch, size: 48, color: Colors.blue),
            const SizedBox(height: 16),
            const Text(
              'Sync with Wearable Device',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Connect your smartwatch or fitness tracker to automatically sync health data.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: 'Connect Device',
              onPressed: () {
                // Implement wearable sync
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Wearable sync coming soon!')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddLogDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Health Log'),
        content: const Text('Manual logging feature coming soon!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showEditMetricDialog(String metric) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit $metric'),
        content: TextField(
          decoration: InputDecoration(labelText: 'Enter $metric value'),
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              // Update metric
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
