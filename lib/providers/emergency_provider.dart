import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:health/services/firestore_service.dart';

class EmergencyContact {
  final String id;
  final String name;
  final String phone;
  final String relation;
  final String? address;
  final DateTime createdAt;

  EmergencyContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.relation,
    this.address,
    required this.createdAt,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> json, String id) {
    return EmergencyContact(
      id: id,
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      relation: json['relation'] ?? '',
      address: json['address'],
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      'relation': relation,
      'address': address,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

class Doctor {
  final String id;
  final String name;
  final String specialty;
  final String phone;
  final String email;
  final String hospital;
  final bool isAvailable;
  final double rating;
  final int experience;
  final String profileImage;

  Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.phone,
    required this.email,
    required this.hospital,
    required this.isAvailable,
    required this.rating,
    required this.experience,
    required this.profileImage,
  });

  factory Doctor.fromJson(Map<String, dynamic> json, String id) {
    return Doctor(
      id: id,
      name: json['name'] ?? '',
      specialty: json['specialty'] ?? '',
      phone: json['phone'] ?? '',
      email: json['email'] ?? '',
      hospital: json['hospital'] ?? '',
      isAvailable: json['isAvailable'] ?? false,
      rating: (json['rating'] ?? 0.0).toDouble(),
      experience: json['experience'] ?? 0,
      profileImage: json['profileImage'] ?? '',
    );
  }
}

class EmergencyProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  List<EmergencyContact> _emergencyContacts = [];
  List<Doctor> _doctors = [];
  bool _isEmergencyActive = false;
  Position? _currentPosition;
  String? _emergencyAlertId;
  Timer? _locationUpdateTimer;

  // Getters
  List<EmergencyContact> get emergencyContacts => _emergencyContacts;
  List<Doctor> get doctors => _doctors;
  bool get isEmergencyActive => _isEmergencyActive;
  Position? get currentPosition => _currentPosition;
  String? get emergencyAlertId => _emergencyAlertId;

  // Available doctors
  List<Doctor> get availableDoctors =>
      _doctors.where((doctor) => doctor.isAvailable).toList();

  // Doctors by specialty
  List<Doctor> getDoctorsBySpecialty(String specialty) {
    return _doctors.where((doctor) =>
        doctor.specialty.toLowerCase() == specialty.toLowerCase()).toList();
  }

  EmergencyProvider() {
    _initializeLocation();
    _loadDoctors(); // Load from mock data for now
  }

  Future<void> _initializeLocation() async {
    try {
      // Request location permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        // Get initial position
        _currentPosition = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        notifyListeners();

        // Start location updates during emergency
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10, // Update every 10 meters
          ),
        ).listen((Position position) {
          if (_isEmergencyActive) {
            _currentPosition = position;
            notifyListeners();
            _updateEmergencyLocation();
          }
        });
      }
    } catch (e) {
      print('Error initializing location: $e');
    }
  }

  Future<void> _loadDoctors() async {
    // Mock data - in production, load from Firestore
    _doctors = [
      Doctor(
        id: '1',
        name: 'Dr. Sarah Johnson',
        specialty: 'General Physician',
        phone: '+1-555-0101',
        email: 'sarah.johnson@hospital.com',
        hospital: 'City General Hospital',
        isAvailable: true,
        rating: 4.8,
        experience: 12,
        profileImage: '',
      ),
      Doctor(
        id: '2',
        name: 'Dr. Michael Chen',
        specialty: 'Cardiologist',
        phone: '+1-555-0102',
        email: 'michael.chen@heartcenter.com',
        hospital: 'Heart & Vascular Center',
        isAvailable: false,
        rating: 4.9,
        experience: 15,
        profileImage: '',
      ),
      Doctor(
        id: '3',
        name: 'Dr. Emily Davis',
        specialty: 'Dermatologist',
        phone: '+1-555-0103',
        email: 'emily.davis@skinclinic.com',
        hospital: 'Advanced Skin Care',
        isAvailable: true,
        rating: 4.7,
        experience: 8,
        profileImage: '',
      ),
    ];
    notifyListeners();
  }

  // Load emergency contacts for user
  Future<void> loadEmergencyContacts(String userId) async {
    try {
      final contacts = await _firestoreService.getEmergencyContacts(userId);
      _emergencyContacts = contacts.map((contact) =>
          EmergencyContact.fromJson(contact, contact['id'])).toList();
      notifyListeners();
    } catch (e) {
      print('Error loading emergency contacts: $e');
    }
  }

  // Add emergency contact
  Future<bool> addEmergencyContact({
    required String userId,
    required String name,
    required String phone,
    required String relation,
    String? address,
  }) async {
    try {
      final contact = EmergencyContact(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        phone: phone,
        relation: relation,
        address: address,
        createdAt: DateTime.now(),
      );

      await _firestoreService.saveEmergencyContact(userId, contact.toJson());
      _emergencyContacts.add(contact);
      notifyListeners();
      return true;
    } catch (e) {
      print('Error adding emergency contact: $e');
      return false;
    }
  }

  // Activate emergency alert
  Future<bool> activateEmergency({
    required String userId,
    required String alertType,
    String? description,
  }) async {
    if (_isEmergencyActive) return false;

    try {
      _isEmergencyActive = true;
      _emergencyAlertId = DateTime.now().millisecondsSinceEpoch.toString();

      // Create emergency alert document
      final alertData = {
        'userId': userId,
        'alertId': _emergencyAlertId,
        'alertType': alertType,
        'description': description,
        'status': 'active',
        'location': _currentPosition != null ? {
          'latitude': _currentPosition!.latitude,
          'longitude': _currentPosition!.longitude,
          'accuracy': _currentPosition!.accuracy,
        } : null,
        'activatedAt': FieldValue.serverTimestamp(),
        'contactsNotified': _emergencyContacts.map((c) => c.name).toList(),
      };

      // Save to Firestore
      await FirebaseFirestore.instance
          .collection('emergency_alerts')
          .doc(_emergencyAlertId)
          .set(alertData);

      // Send notifications to emergency contacts
      await _notifyEmergencyContacts(alertType, description);

      // Start location updates
      _startLocationUpdates();

      notifyListeners();
      return true;
    } catch (e) {
      print('Error activating emergency: $e');
      _isEmergencyActive = false;
      _emergencyAlertId = null;
      notifyListeners();
      return false;
    }
  }

  // Deactivate emergency alert
  Future<bool> deactivateEmergency() async {
    if (!_isEmergencyActive) return false;

    try {
      // Update emergency alert status
      if (_emergencyAlertId != null) {
        await FirebaseFirestore.instance
            .collection('emergency_alerts')
            .doc(_emergencyAlertId)
            .update({
              'status': 'resolved',
              'resolvedAt': FieldValue.serverTimestamp(),
            });
      }

      _isEmergencyActive = false;
      _emergencyAlertId = null;
      _stopLocationUpdates();

      notifyListeners();
      return true;
    } catch (e) {
      print('Error deactivating emergency: $e');
      return false;
    }
  }

  // Notify emergency contacts
  Future<void> _notifyEmergencyContacts(String alertType, String? description) async {
    // In production, this would send push notifications and SMS
    // For now, we'll just log the notification
    for (final contact in _emergencyContacts) {
      print('Notifying ${contact.name} (${contact.phone}) about $alertType emergency');

      // TODO: Implement actual notification sending
      // - Send push notifications via FCM
      // - Send SMS alerts
      // - Make emergency calls if configured
    }
  }

  // Update emergency location
  Future<void> _updateEmergencyLocation() async {
    if (!_isEmergencyActive || _emergencyAlertId == null || _currentPosition == null) {
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('emergency_alerts')
          .doc(_emergencyAlertId)
          .update({
            'location': {
              'latitude': _currentPosition!.latitude,
              'longitude': _currentPosition!.longitude,
              'accuracy': _currentPosition!.accuracy,
              'lastUpdate': FieldValue.serverTimestamp(),
            },
          });
    } catch (e) {
      print('Error updating emergency location: $e');
    }
  }

  // Start/stop location updates during emergency
  void _startLocationUpdates() {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = Timer.periodic(
      const Duration(seconds: 30), // Update every 30 seconds
      (timer) => _updateEmergencyLocation(),
    );
  }

  void _stopLocationUpdates() {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = null;
  }

  // Book appointment with doctor
  Future<bool> bookAppointment({
    required String userId,
    required Doctor doctor,
    required DateTime appointmentDate,
    required String reason,
  }) async {
    try {
      final appointmentData = {
        'userId': userId,
        'doctorId': doctor.id,
        'doctorName': doctor.name,
        'specialty': doctor.specialty,
        'appointmentDate': appointmentDate.toIso8601String(),
        'reason': reason,
        'status': 'scheduled',
        'createdAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('appointments')
          .add(appointmentData);

      return true;
    } catch (e) {
      print('Error booking appointment: $e');
      return false;
    }
  }

  // Get user's appointments
  Future<List<Map<String, dynamic>>> getUserAppointments(String userId) async {
    try {
      final query = await FirebaseFirestore.instance
          .collection('appointments')
          .where('userId', isEqualTo: userId)
          .orderBy('appointmentDate', descending: false)
          .get();

      return query.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();
    } catch (e) {
      print('Error getting appointments: $e');
      return [];
    }
  }

  // Initialize Firebase Messaging for notifications
  Future<void> initializeNotifications() async {
    // Request permission
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // Get FCM token
      String? token = await _firebaseMessaging.getToken();
      print('FCM Token: $token');

      // TODO: Save token to user's document for targeted notifications
    }

    // Handle incoming messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Received message: ${message.notification?.title}');
      // TODO: Show local notification
    });
  }

  // Clean up resources
  void dispose() {
    _locationUpdateTimer?.cancel();
    super.dispose();
  }
}
