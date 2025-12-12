import 'package:flutter/material.dart';
import 'package:health/models/user.dart';
import 'package:health/services/firestore_service.dart';

class UserProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  UserModel? _userProfile;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Load user profile from Firestore
  Future<void> loadUserProfile(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _userProfile = await _firestoreService.getUserProfile(userId);
    } catch (e) {
      _errorMessage = 'Failed to load profile: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update user profile in Firestore
  Future<bool> updateUserProfile(Map<String, dynamic> updates) async {
    if (_userProfile == null) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _firestoreService.updateUserProfile(_userProfile!.id, updates);

      // Update local profile
      final updatedProfile = await _firestoreService.getUserProfile(_userProfile!.id);
      if (updatedProfile != null) {
        _userProfile = updatedProfile;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update profile: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Update specific profile fields
  Future<bool> updateProfileFields({
    String? displayName,
    String? phoneNumber,
    DateTime? dateOfBirth,
    String? gender,
    double? height,
    double? weight,
    String? bloodGroup,
    List<String>? allergies,
    List<String>? medications,
  }) async {
    final updates = <String, dynamic>{};

    if (displayName != null) updates['displayName'] = displayName;
    if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;
    if (dateOfBirth != null) updates['dateOfBirth'] = dateOfBirth.toIso8601String();
    if (gender != null) updates['gender'] = gender;
    if (height != null) updates['height'] = height;
    if (weight != null) updates['weight'] = weight;
    if (bloodGroup != null) updates['bloodGroup'] = bloodGroup;
    if (allergies != null) updates['allergies'] = allergies;
    if (medications != null) updates['medications'] = medications;

    return await updateUserProfile(updates);
  }

  // Save emergency contact
  Future<bool> saveEmergencyContact(Map<String, dynamic> contact) async {
    if (_userProfile == null) return false;

    try {
      await _firestoreService.saveEmergencyContact(_userProfile!.id, contact);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save emergency contact: $e';
      notifyListeners();
      return false;
    }
  }

  // Get emergency contacts
  Future<List<Map<String, dynamic>>> getEmergencyContacts() async {
    if (_userProfile == null) return [];

    try {
      return await _firestoreService.getEmergencyContacts(_userProfile!.id);
    } catch (e) {
      _errorMessage = 'Failed to load emergency contacts: $e';
      notifyListeners();
      return [];
    }
  }

  // Check if profile is complete
  bool get isProfileComplete {
    if (_userProfile == null) return false;

    return _userProfile!.displayName != null &&
           _userProfile!.displayName!.isNotEmpty &&
           _userProfile!.dateOfBirth != null &&
           _userProfile!.gender != null &&
           _userProfile!.height != null &&
           _userProfile!.weight != null;
  }

  // Clear profile data (on logout)
  void clearProfile() {
    _userProfile = null;
    _errorMessage = null;
    notifyListeners();
  }

  // Set profile data (when loaded from auth)
  void setUserProfile(UserModel profile) {
    _userProfile = profile;
    notifyListeners();
  }
}
