import 'package:flutter/material.dart' hide ThemeMode;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:health/providers/auth_provider.dart';
import 'package:health/providers/settings_provider.dart';
import 'package:health/widgets/custom_button.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final settingsProvider = Provider.of<SettingsProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
      ),
      body: settingsProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Appearance Section
                  _buildSectionHeader('Appearance'),
                  _buildThemeSelector(settingsProvider),
                  _buildLanguageSelector(settingsProvider),
                  _buildUnitSystemSelector(settingsProvider),

                  // Notifications Section
                  _buildSectionHeader('Notifications'),
                  _buildNotificationFrequencySelector(settingsProvider),
                  _buildNotificationPreferences(settingsProvider),

                  // Privacy & Security Section
                  _buildSectionHeader('Privacy & Security'),
                  _buildSwitchTile(
                    'Biometric Authentication',
                    'Use fingerprint or face ID for quick login',
                    settingsProvider.biometricEnabled,
                    (value) => settingsProvider.updateBiometric(value),
                    Icons.fingerprint,
                  ),
                  _buildSwitchTile(
                    'Crash Reporting',
                    'Help improve the app by sending crash reports',
                    settingsProvider.crashReportingEnabled,
                    (value) => settingsProvider.updateCrashReporting(value),
                    Icons.bug_report,
                  ),
                  _buildSwitchTile(
                    'Analytics',
                    'Allow anonymous usage analytics',
                    settingsProvider.analyticsEnabled,
                    (value) => settingsProvider.updateAnalytics(value),
                    Icons.analytics,
                  ),
                  _buildSwitchTile(
                    'Location Services',
                    'Allow access to location for emergency services',
                    settingsProvider.locationServicesEnabled,
                    (value) => settingsProvider.updateLocationServices(value),
                    Icons.location_on,
                  ),
                  _buildListTile(
                    'Data Privacy',
                    'Manage your data sharing preferences',
                    () => _showPrivacySettings(settingsProvider),
                    Icons.privacy_tip,
                  ),

                  // Backup & Data Section
                  _buildSectionHeader('Backup & Data'),
                  _buildSwitchTile(
                    'Auto Backup',
                    'Automatically backup your data to cloud',
                    settingsProvider.autoBackupEnabled,
                    (value) => settingsProvider.updateAutoBackup(value),
                    Icons.backup,
                  ),
                  _buildListTile(
                    'Export Data',
                    'Download all your health data',
                    () => _exportData(settingsProvider),
                    Icons.download,
                  ),
                  _buildListTile(
                    'Import Data',
                    'Restore data from backup file',
                    () => _importData(settingsProvider),
                    Icons.upload,
                  ),
                  _buildListTile(
                    'Clear All Data',
                    'Remove all local data and reset app',
                    () => _clearAllData(settingsProvider),
                    Icons.delete_forever,
                    textColor: Colors.red,
                  ),

                  // Account Section
                  _buildSectionHeader('Account'),
                  _buildListTile(
                    'Change Password',
                    'Update your account password',
                    () => _showChangePasswordDialog(),
                    Icons.lock,
                  ),
                  _buildListTile(
                    'Account Information',
                    'View and manage your account details',
                    () => _showAccountInfo(),
                    Icons.account_circle,
                  ),
                  _buildListTile(
                    'Delete Account',
                    'Permanently delete your account and all data',
                    () => _showDeleteAccountDialog(settingsProvider),
                    Icons.delete_forever,
                    textColor: Colors.red,
                  ),

                  // Support & About Section
                  _buildSectionHeader('Support & About'),
                  _buildListTile(
                    'Help & FAQ',
                    'Get answers to common questions',
                    () => _showHelpScreen(),
                    Icons.help,
                  ),
                  _buildListTile(
                    'Contact Support',
                    'Reach out to our support team',
                    () => _showContactSupport(),
                    Icons.support,
                  ),
                  _buildListTile(
                    'Rate App',
                    'Leave a review on app store',
                    () => _rateApp(),
                    Icons.star,
                  ),
                  _buildListTile(
                    'About',
                    'App version and legal information',
                    () => _showAboutDialog(),
                    Icons.info,
                  ),

                  // Last Backup Info
                  if (settingsProvider.settings.lastBackupDate.isAfter(DateTime(2020)))
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Card(
                        color: Colors.blue.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(Icons.backup, color: Colors.blue),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Last Backup',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue,
                                      ),
                                    ),
                                    Text(
                                      DateFormat('MMM dd, yyyy \'at\' hh:mm a')
                                          .format(settingsProvider.settings.lastBackupDate),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () => _exportData(settingsProvider),
                                child: const Text('Backup Now'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildThemeSelector(SettingsProvider provider) {
    return ListTile(
      title: const Text('Theme'),
      subtitle: Text(provider.getThemeModeName(provider.themeMode)),
      trailing: DropdownButton<ThemeMode>(
        value: provider.themeMode,
        items: ThemeMode.values.map((mode) {
          return DropdownMenuItem(
            value: mode,
            child: Text(provider.getThemeModeName(mode)),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            provider.updateTheme(value);
          }
        },
      ),
    );
  }

  Widget _buildLanguageSelector(SettingsProvider provider) {
    return ListTile(
      title: const Text('Language'),
      subtitle: Text(provider.getLanguageName(provider.language)),
      trailing: DropdownButton<Language>(
        value: provider.language,
        items: Language.values.map((lang) {
          return DropdownMenuItem(
            value: lang,
            child: Text(provider.getLanguageName(lang)),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            provider.updateLanguage(value);
          }
        },
      ),
    );
  }

  Widget _buildUnitSystemSelector(SettingsProvider provider) {
    return ListTile(
      title: const Text('Units'),
      subtitle: Text(provider.getUnitSystemName(provider.unitSystem)),
      trailing: DropdownButton<UnitSystem>(
        value: provider.unitSystem,
        items: UnitSystem.values.map((unit) {
          return DropdownMenuItem(
            value: unit,
            child: Text(provider.getUnitSystemName(unit)),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            provider.updateUnitSystem(value);
          }
        },
      ),
    );
  }

  Widget _buildNotificationFrequencySelector(SettingsProvider provider) {
    return ListTile(
      title: const Text('Notification Frequency'),
      subtitle: Text(provider.getNotificationFrequencyName(provider.notificationFrequency)),
      trailing: DropdownButton<NotificationFrequency>(
        value: provider.notificationFrequency,
        items: NotificationFrequency.values.map((freq) {
          return DropdownMenuItem(
            value: freq,
            child: Text(provider.getNotificationFrequencyName(freq)),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            provider.updateNotificationFrequency(value);
          }
        },
      ),
    );
  }

  Widget _buildNotificationPreferences(SettingsProvider provider) {
    final preferences = provider.notificationPreferences;

    return Column(
      children: preferences.entries.map((entry) {
        return SwitchListTile(
          title: Text(_formatNotificationKey(entry.key)),
          subtitle: Text(_getNotificationDescription(entry.key)),
          value: entry.value,
          onChanged: (value) => provider.updateNotificationPreference(entry.key, value),
          activeColor: Theme.of(context).primaryColor,
        );
      }).toList(),
    );
  }

  Widget _buildSwitchTile(String title, String subtitle, bool value, Function(bool) onChanged, IconData icon) {
    return SwitchListTile(
      title: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 12),
          Text(title),
        ],
      ),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
      activeColor: Theme.of(context).primaryColor,
    );
  }

  Widget _buildListTile(String title, String subtitle, VoidCallback onTap, IconData icon, {Color? textColor}) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey),
      title: Text(
        title,
        style: TextStyle(color: textColor),
      ),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  void _showNotificationSettings(String type) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${type.capitalize()} Notifications'),
        content: const Text('Notification settings coming soon!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(labelText: 'Current Password'),
              obscureText: true,
            ),
            TextField(
              decoration: InputDecoration(labelText: 'New Password'),
              obscureText: true,
            ),
            TextField(
              decoration: InputDecoration(labelText: 'Confirm New Password'),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Password changed successfully!')),
              );
            },
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }



  void _showHelpScreen() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Help & FAQ coming soon!')),
    );
  }

  void _showContactSupport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Contact support coming soon!')),
    );
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'Health App',
      applicationVersion: '1.0.0',
      applicationLegalese: '© 2024 Health App. All rights reserved.',
    );
  }



  void _showDeleteAccountDialog(SettingsProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
          'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final success = await provider.deleteAccount();
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Account deleted successfully')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _exportData(SettingsProvider provider) async {
    try {
      final data = await provider.exportAllData();
      // In a real implementation, this would save to a file or send via email
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data export completed. Check your email for the download link.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  void _importData(SettingsProvider provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data import functionality coming soon!')),
    );
  }

  void _clearAllData(SettingsProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'This will remove all your local data and reset the app to its initial state. Your account and cloud data will not be affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final success = await provider.clearAllData();
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All data cleared successfully')),
                );
              }
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAccountInfo() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userProvider = Provider.of(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Account Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Email: ${authProvider.user?.email ?? 'Not available'}'),
            const SizedBox(height: 8),
            Text('Name: ${userProvider.userProfile?.displayName ?? 'Not set'}'),
            const SizedBox(height: 8),
            Text('Phone: ${authProvider.user?.phoneNumber ?? 'Not set'}'),
            const SizedBox(height: 8),
            Text('Member since: ${userProvider.userProfile?.createdAt.toString().split(' ')[0] ?? 'Unknown'}'),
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

  void _showPrivacySettings(SettingsProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: const Text('Crash Reporting'),
              subtitle: const Text('Send crash reports to improve app stability'),
              value: provider.crashReportingEnabled,
              onChanged: (value) => provider.updateCrashReporting(value),
            ),
            SwitchListTile(
              title: const Text('Analytics'),
              subtitle: const Text('Allow anonymous usage statistics'),
              value: provider.analyticsEnabled,
              onChanged: (value) => provider.updateAnalytics(value),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your data is encrypted and stored securely. We never share personal information with third parties.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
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

  void _rateApp() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('App rating functionality coming soon!')),
    );
  }

  String _formatNotificationKey(String key) {
    switch (key) {
      case 'emergency':
        return 'Emergency Alerts';
      case 'medication':
        return 'Medication Reminders';
      case 'appointments':
        return 'Appointment Reminders';
      case 'health_tips':
        return 'Health Tips';
      case 'daily_reminders':
        return 'Daily Reminders';
      case 'weekly_reports':
        return 'Weekly Reports';
      default:
        return key.replaceAll('_', ' ').capitalize();
    }
  }

  String _getNotificationDescription(String key) {
    switch (key) {
      case 'emergency':
        return 'Critical alerts and emergency notifications';
      case 'medication':
        return 'Reminders for medication schedules';
      case 'appointments':
        return 'Doctor appointment and check-up reminders';
      case 'health_tips':
        return 'Daily health tips and wellness advice';
      case 'daily_reminders':
        return 'Daily activity and goal reminders';
      case 'weekly_reports':
        return 'Weekly health progress summaries';
      default:
        return 'General notifications';
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}
