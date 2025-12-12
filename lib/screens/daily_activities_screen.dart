import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:health/providers/auth_provider.dart';
import 'package:health/providers/notifications_provider.dart';
import 'package:health/widgets/custom_button.dart';

class DailyActivitiesScreen extends StatefulWidget {
  const DailyActivitiesScreen({super.key});

  @override
  State<DailyActivitiesScreen> createState() => _DailyActivitiesScreenState();
}

class _DailyActivitiesScreenState extends State<DailyActivitiesScreen> {
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final notificationsProvider = Provider.of<NotificationsProvider>(context, listen: false);
    await notificationsProvider.loadFromStorage();
  }

  @override
  Widget build(BuildContext context) {
    final notificationsProvider = Provider.of<NotificationsProvider>(context);
    final progress = notificationsProvider.getDailyProgress();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Activities'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _showSettingsDialog(notificationsProvider),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Daily Progress Header
            _buildProgressHeader(progress),

            const SizedBox(height: 24),

            // Today's Activities
            const Text(
              'Today\'s Activities',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            ...notificationsProvider.todayActivities.map((activity) =>
              _buildActivityCard(activity, notificationsProvider)),

            const SizedBox(height: 24),

            // Quick Add Activity
            _buildQuickAddSection(notificationsProvider),

            const SizedBox(height: 24),

            // Habit Streaks
            _buildHabitStreaksSection(notificationsProvider),

            const SizedBox(height: 24),

            // Medication Reminders
            _buildMedicationRemindersSection(notificationsProvider),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressHeader(Map<String, dynamic> progress) {
    final completed = progress['completed'] as int;
    final total = progress['total'] as int;
    final percentage = progress['percentage'] as double;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade400, Colors.blue.shade600],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Daily Progress',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$completed/$total Complete',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: Colors.white.withOpacity(0.3),
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            '${percentage.toStringAsFixed(1)}% Complete',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(DailyActivity activity, NotificationsProvider provider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _getActivityColor(activity.type).withOpacity(0.1),
                  child: Icon(
                    _getActivityIcon(activity.type),
                    color: _getActivityColor(activity.type),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        activity.description,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (activity.isCompleted)
                  const Icon(Icons.check_circle, color: Colors.green),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: activity.progress,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _getActivityColor(activity.type),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${activity.currentValue}/${activity.targetValue}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildIncrementButton(
                  icon: Icons.remove,
                  onPressed: activity.currentValue > 0
                      ? () => provider.updateActivityProgress(
                          activity.id, activity.currentValue - 1)
                      : null,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                    ),
                    controller: TextEditingController(text: activity.currentValue.toString()),
                    onSubmitted: (value) {
                      final newValue = int.tryParse(value) ?? activity.currentValue;
                      provider.updateActivityProgress(activity.id, newValue);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                _buildIncrementButton(
                  icon: Icons.add,
                  onPressed: activity.currentValue < activity.targetValue
                      ? () => provider.updateActivityProgress(
                          activity.id, activity.currentValue + 1)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIncrementButton({required IconData icon, required VoidCallback? onPressed}) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: onPressed != null ? Theme.of(context).primaryColor : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(8),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 20),
        onPressed: onPressed,
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildQuickAddSection(NotificationsProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Add Activity',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildQuickAddButton(
              'Water',
              Icons.water_drop,
              Colors.blue,
              () => _quickAddActivity(provider, 'water', 'Drink Water', 'Stay hydrated', 8),
            ),
            _buildQuickAddButton(
              'Exercise',
              Icons.fitness_center,
              Colors.orange,
              () => _quickAddActivity(provider, 'exercise', 'Exercise', 'Physical activity', 30),
            ),
            _buildQuickAddButton(
              'Reading',
              Icons.book,
              Colors.purple,
              () => _quickAddActivity(provider, 'reading', 'Reading', 'Read for knowledge', 30),
            ),
            _buildQuickAddButton(
              'Custom',
              Icons.add,
              Colors.green,
              () => _showAddCustomActivityDialog(provider),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickAddButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitStreaksSection(NotificationsProvider provider) {
    final streaks = provider.habitStreaks.entries.toList()
      ..sort((a, b) => b.value.currentStreak.compareTo(a.value.currentStreak));

    if (streaks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Habit Streaks',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...streaks.take(3).map((entry) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const Icon(Icons.local_fire_department, color: Colors.orange),
            title: Text('${entry.key} Streak'),
            subtitle: Text('${entry.value.currentStreak} days'),
            trailing: Text(
              'Best: ${entry.value.longestStreak}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        )),
      ],
    );
  }

  Widget _buildMedicationRemindersSection(NotificationsProvider provider) {
    final reminders = provider.activeReminders;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Medication Reminders',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            TextButton.icon(
              onPressed: () => _showAddMedicationDialog(provider),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (reminders.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.medication, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  const Text(
                    'No medication reminders',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => _showAddMedicationDialog(provider),
                    child: const Text('Add Your First Reminder'),
                  ),
                ],
              ),
            ),
          )
        else
          ...reminders.map((reminder) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.medication, color: Colors.red),
              title: Text(reminder.medicationName),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${reminder.dosage} - ${reminder.reminderTimes.length} times daily'),
                  Text(
                    reminder.reminderTimes.map((time) =>
                      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
                    ).join(', '),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
              trailing: IconButton(
                icon: const Icon(Icons.more_vert),
                onPressed: () => _showMedicationOptions(reminder, provider),
              ),
            ),
          )),
      ],
    );
  }

  // Helper methods
  Future<void> _quickAddActivity(
    NotificationsProvider provider,
    String type,
    String title,
    String description,
    int target,
  ) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    await provider.addCustomActivity(
      userId: authProvider.user!.uid,
      type: type,
      title: title,
      description: description,
      targetValue: target,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title activity added!')),
    );
  }

  void _showAddCustomActivityDialog(NotificationsProvider provider) {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final targetController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Custom Activity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Activity Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: targetController,
              decoration: const InputDecoration(labelText: 'Daily Target'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final authProvider = Provider.of<AuthProvider>(context, listen: false);
              if (authProvider.user != null) {
                final target = int.tryParse(targetController.text) ?? 1;
                await provider.addCustomActivity(
                  userId: authProvider.user!.uid,
                  type: 'custom',
                  title: titleController.text,
                  description: descriptionController.text,
                  targetValue: target,
                );
                Navigator.of(context).pop();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog(NotificationsProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: const Text('Enable Notifications'),
              value: provider.notificationsEnabled,
              onChanged: (value) => provider.toggleNotifications(value),
            ),
            ListTile(
              title: const Text('Setup Daily Reminders'),
              subtitle: const Text('Configure automatic reminders'),
              onTap: () async {
                await provider.setupDailyReminders();
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Daily reminders configured!')),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAddMedicationDialog(NotificationsProvider provider) {
    final nameController = TextEditingController();
    final dosageController = TextEditingController();
    final notesController = TextEditingController();
    List<TimeOfDay> reminderTimes = [const TimeOfDay(hour: 8, minute: 0)];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add Medication Reminder'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Medication Name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: dosageController,
                  decoration: const InputDecoration(labelText: 'Dosage (e.g., 500mg)'),
                ),
                const SizedBox(height: 16),
                const Text('Reminder Times:'),
                ...reminderTimes.asMap().entries.map((entry) {
                  final index = entry.key;
                  final time = entry.value;
                  return ListTile(
                    title: Text('${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: reminderTimes.length > 1 ? () {
                        setState(() {
                          reminderTimes.removeAt(index);
                        });
                      } : null,
                    ),
                  );
                }),
                TextButton.icon(
                  onPressed: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: const TimeOfDay(hour: 8, minute: 0),
                    );
                    if (time != null) {
                      setState(() {
                        reminderTimes.add(time);
                      });
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add Time'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(labelText: 'Notes (Optional)'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final authProvider = Provider.of<AuthProvider>(context, listen: false);
                if (authProvider.user != null) {
                  final success = await provider.addMedicationReminder(
                    userId: authProvider.user!.uid,
                    medicationName: nameController.text,
                    dosage: dosageController.text,
                    reminderTimes: reminderTimes,
                    startDate: DateTime.now(),
                    notes: notesController.text,
                  );

                  if (success) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Medication reminder added!')),
                    );
                  }
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showMedicationOptions(MedicationReminder reminder, NotificationsProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit),
            title: const Text('Edit Reminder'),
            onTap: () {
              Navigator.of(context).pop();
              // TODO: Implement edit functionality
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('Delete Reminder'),
            onTap: () {
              Navigator.of(context).pop();
              // TODO: Implement delete functionality
            },
          ),
        ],
      ),
    );
  }

  Color _getActivityColor(String type) {
    switch (type) {
      case 'water':
        return Colors.blue;
      case 'exercise':
        return Colors.orange;
      case 'sleep':
        return Colors.purple;
      case 'meditation':
        return Colors.green;
      case 'reading':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  IconData _getActivityIcon(String type) {
    switch (type) {
      case 'water':
        return Icons.water_drop;
      case 'exercise':
        return Icons.fitness_center;
      case 'sleep':
        return Icons.bedtime;
      case 'meditation':
        return Icons.self_improvement;
      case 'reading':
        return Icons.book;
      default:
        return Icons.star;
    }
  }
}
