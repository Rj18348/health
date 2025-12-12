import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:health/providers/auth_provider.dart';
import 'package:health/providers/emergency_provider.dart';
import 'package:health/providers/user_provider.dart';
import 'package:health/widgets/custom_button.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);

    if (authProvider.user != null) {
      await emergencyProvider.loadEmergencyContacts(authProvider.user!.uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final emergencyProvider = Provider.of<EmergencyProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency & Doctor'),
        backgroundColor: emergencyProvider.isEmergencyActive ? Colors.red : null,
        elevation: 0,
      ),
      body: emergencyProvider.isEmergencyActive
          ? _buildEmergencyActiveView(emergencyProvider)
          : _buildNormalView(emergencyProvider),
      floatingActionButton: emergencyProvider.isEmergencyActive
          ? FloatingActionButton(
              onPressed: () => _deactivateEmergency(emergencyProvider),
              backgroundColor: Colors.green,
              child: const Icon(Icons.check),
            )
          : FloatingActionButton.extended(
              onPressed: () => _showEmergencyDialog(emergencyProvider),
              backgroundColor: Colors.red,
              icon: const Icon(Icons.emergency),
              label: const Text('SOS'),
            ),
    );
  }

  Widget _buildNormalView(EmergencyProvider emergencyProvider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Emergency Section
          Card(
            color: Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(
                    Icons.emergency,
                    size: 48,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Emergency SOS',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tap the SOS button to send emergency alert with your location to contacts and emergency services.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.red),
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    text: 'Test Emergency Alert',
                    backgroundColor: Colors.orange,
                    onPressed: () => _showEmergencyTestDialog(emergencyProvider),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Emergency Contacts Section
          const Text(
            'Emergency Contacts',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          if (emergencyProvider.emergencyContacts.isEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Icon(Icons.contact_phone, size: 48, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text(
                      'No Emergency Contacts',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Add emergency contacts for faster response during emergencies.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    CustomButton(
                      text: 'Add Contact',
                      onPressed: () => _showAddContactDialog(emergencyProvider),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            ...emergencyProvider.emergencyContacts.map((contact) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.shade100,
                      child: const Icon(
                        Icons.contact_phone,
                        color: Colors.blue,
                      ),
                    ),
                    title: Text(contact.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(contact.relation),
                        Text(
                          contact.phone,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.call, color: Colors.green),
                      onPressed: () => _callContact(contact),
                    ),
                  ),
                )),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: () => _showAddContactDialog(emergencyProvider),
                icon: const Icon(Icons.add),
                label: const Text('Add Emergency Contact'),
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Available Doctors Section
          const Text(
            'Available Doctors',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          ...emergencyProvider.availableDoctors.map((doctor) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green.shade100,
                    child: const Icon(
                      Icons.local_hospital,
                      color: Colors.green,
                    ),
                  ),
                  title: Text(doctor.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${doctor.specialty} • ${doctor.hospital}'),
                      Row(
                        children: [
                          const Icon(Icons.star, size: 14, color: Colors.amber),
                          const SizedBox(width: 4),
                          Text(
                            '${doctor.rating} (${doctor.experience} years)',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.call, color: Colors.green),
                        onPressed: () => _callDoctor(doctor),
                      ),
                      IconButton(
                        icon: const Icon(Icons.calendar_today, color: Colors.blue),
                        onPressed: () => _bookAppointment(doctor),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chat, color: Colors.purple),
                        onPressed: () => _chatWithDoctor(doctor),
                      ),
                    ],
                  ),
                ),
              )),

          const SizedBox(height: 24),

          // Quick Actions
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _buildQuickActionCard(
                  'My Appointments',
                  Icons.calendar_today,
                  Colors.blue,
                  () => _showMyAppointments(emergencyProvider),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildQuickActionCard(
                  'Medical ID',
                  Icons.credit_card,
                  Colors.purple,
                  () => _showMedicalId(),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Emergency Services
          const Text(
            'Emergency Services',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _buildEmergencyServiceCard(
                  'Ambulance',
                  Icons.local_shipping,
                  Colors.red,
                  () => _callEmergencyService('Ambulance', '108'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildEmergencyServiceCard(
                  'Police',
                  Icons.local_police,
                  Colors.blue,
                  () => _callEmergencyService('Police', '100'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyActiveView(EmergencyProvider emergencyProvider) {
    final position = emergencyProvider.currentPosition;
    final locationText = position != null
        ? '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}'
        : 'Getting location...';

    return Container(
      color: Colors.red.shade50,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.emergency,
              size: 80,
              color: Colors.red,
            ),
            const SizedBox(height: 24),
            const Text(
              'EMERGENCY ALERT ACTIVE',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'Location: $locationText',
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Emergency services and contacts have been notified.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            CustomButton(
              text: 'Cancel Emergency',
              backgroundColor: Colors.green,
              onPressed: () => _deactivateEmergency(emergencyProvider),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencyServiceCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmergencyDialog(EmergencyProvider emergencyProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Activate Emergency SOS'),
        content: const Text(
          'This will send an emergency alert with your current location to all emergency contacts and local emergency services. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _activateEmergency(emergencyProvider, 'Medical Emergency');
            },
            child: const Text('Activate SOS', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _activateEmergency(EmergencyProvider emergencyProvider, String alertType) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (authProvider.user == null) return;

    final success = await emergencyProvider.activateEmergency(
      userId: authProvider.user!.uid,
      alertType: alertType,
      description: 'Emergency alert activated from Health App',
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Emergency alert sent! Help is on the way.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deactivateEmergency(EmergencyProvider emergencyProvider) async {
    final success = await emergencyProvider.deactivateEmergency();

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Emergency alert cancelled.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _showEmergencyTestDialog(EmergencyProvider emergencyProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Test Emergency Alert'),
        content: const Text(
          'This will simulate an emergency alert. Your location will be shared with emergency contacts. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _activateEmergency(emergencyProvider, 'Test Emergency');
            },
            child: const Text('Test', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAddContactDialog(EmergencyProvider emergencyProvider) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final relationController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Emergency Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: 'Phone Number'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: relationController,
              decoration: const InputDecoration(labelText: 'Relationship'),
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
                final success = await emergencyProvider.addEmergencyContact(
                  userId: authProvider.user!.uid,
                  name: nameController.text.trim(),
                  phone: phoneController.text.trim(),
                  relation: relationController.text.trim(),
                );

                if (success && mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Emergency contact added successfully')),
                  );
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _callContact(EmergencyContact contact) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Calling ${contact.name}...')),
    );
  }

  void _callDoctor(Doctor doctor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Calling ${doctor.name}...')),
    );
  }

  void _bookAppointment(Doctor doctor) {
    showDialog(
      context: context,
      builder: (context) {
        DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
        final reasonController = TextEditingController();

        return AlertDialog(
          title: Text('Book Appointment with ${doctor.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Date'),
                subtitle: Text(DateFormat('MMM dd, yyyy').format(selectedDate)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                  );
                  if (picked != null) {
                    setState(() {
                      selectedDate = picked;
                    });
                  }
                },
              ),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(labelText: 'Reason for visit'),
                maxLines: 2,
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
                final emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);

                if (authProvider.user != null) {
                  final success = await emergencyProvider.bookAppointment(
                    userId: authProvider.user!.uid,
                    doctor: doctor,
                    appointmentDate: selectedDate,
                    reason: reasonController.text.trim(),
                  );

                  if (success && mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Appointment booked successfully')),
                    );
                  }
                }
              },
              child: const Text('Book'),
            ),
          ],
        );
      },
    );
  }

  void _chatWithDoctor(Doctor doctor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Opening chat with ${doctor.name}')),
    );
  }

  void _showMyAppointments(EmergencyProvider emergencyProvider) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('My Appointments - Coming soon!')),
    );
  }

  void _showMedicalId() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);

    final user = userProvider.userProfile;
    final emergencyContacts = emergencyProvider.emergencyContacts;

    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.credit_card,
              size: 48,
              color: Colors.purple,
            ),
            const SizedBox(height: 16),
            const Text(
              'Medical ID Card',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              'Name: ${user?.displayName ?? 'Not set'}\n'
              'Blood Type: ${user?.bloodGroup ?? 'Not set'}\n'
              'Emergency Contact: ${emergencyContacts.isNotEmpty ? emergencyContacts.first.name : 'None'}\n'
              'Phone: ${authProvider.user?.phoneNumber ?? 'Not set'}',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            CustomButton(
              text: 'Edit Medical ID',
              onPressed: () {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Medical ID editing coming soon!')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _callEmergencyService(String service, String number) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Calling $service ($number)...')),
    );
  }
}
