import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:health/models/user.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references
  CollectionReference get _users => _firestore.collection('users');

  // User Profile Operations
  Future<void> createUserProfile(UserModel user) async {
    try {
      await _users.doc(user.id).set(user.toJson());
    } catch (e) {
      throw Exception('Failed to create user profile: $e');
    }
  }

  Future<UserModel?> getUserProfile(String userId) async {
    try {
      final doc = await _users.doc(userId).get();
      if (doc.exists) {
        return UserModel.fromJson(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user profile: $e');
    }
  }

  Future<void> updateUserProfile(String userId, Map<String, dynamic> updates) async {
    try {
      await _users.doc(userId).update({
        ...updates,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to update user profile: $e');
    }
  }

  Future<void> deleteUserProfile(String userId) async {
    try {
      await _users.doc(userId).delete();
    } catch (e) {
      throw Exception('Failed to delete user profile: $e');
    }
  }

  // Check if user profile exists
  Future<bool> userProfileExists(String userId) async {
    try {
      final doc = await _users.doc(userId).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  // Check if user has completed profile (basic info filled)
  Future<bool> isProfileComplete(String userId) async {
    try {
      final user = await getUserProfile(userId);
      if (user == null) return false;

      // Check if essential fields are filled
      return user.displayName != null &&
             user.displayName!.isNotEmpty &&
             user.dateOfBirth != null &&
             user.gender != null &&
             user.height != null &&
             user.weight != null;
    } catch (e) {
      return false;
    }
  }

  // Health Data Operations (for future use)
  Future<void> saveHealthRecord(String userId, Map<String, dynamic> healthData) async {
    try {
      await _users.doc(userId).collection('health_records').add({
        ...healthData,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to save health record: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getHealthRecords(String userId, {int limit = 50}) async {
    try {
      final query = await _users
          .doc(userId)
          .collection('health_records')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return query.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();
    } catch (e) {
      throw Exception('Failed to get health records: $e');
    }
  }

  // Emergency Contacts Operations
  Future<void> saveEmergencyContact(String userId, Map<String, dynamic> contact) async {
    try {
      await _users.doc(userId).collection('emergency_contacts').add({
        ...contact,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to save emergency contact: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getEmergencyContacts(String userId) async {
    try {
      final query = await _users.doc(userId).collection('emergency_contacts').get();
      return query.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();
    } catch (e) {
      throw Exception('Failed to get emergency contacts: $e');
    }
  }
}
