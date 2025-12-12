import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:health/models/user.dart' as user_model;
import 'package:health/services/firestore_service.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final GoogleSignIn _googleSignIn;

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  String? _verificationId;
  int? _resendToken;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get verificationId => _verificationId;

  AuthProvider() {
    _googleSignIn = GoogleSignIn();
    _auth.authStateChanges().listen((User? user) async {
      _user = user;
      if (user != null) {
        // User signed in, load their profile
        await _loadUserProfile(user.uid);
      }
      notifyListeners();
    });
  }

  // Load user profile when user signs in
  Future<void> _loadUserProfile(String userId) async {
    try {
      final firestoreService = FirestoreService();
      final profile = await firestoreService.getUserProfile(userId);
      if (profile != null) {
        // Update UserProvider if available in context
        // This will be handled by the AuthWrapper or dashboard
      }
    } catch (e) {
      print('Error loading user profile: $e');
    }
  }

  Future<void> signInWithEmailAndPassword(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> registerWithEmailAndPassword(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _auth.createUserWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> resetPassword(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Phone Authentication Methods
  Future<void> verifyPhoneNumber(String phoneNumber) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
        _isLoading = false;
        notifyListeners();
      },
      verificationFailed: (FirebaseAuthException e) {
        _errorMessage = e.message;
        _isLoading = false;
        notifyListeners();
      },
      codeSent: (String verificationId, int? resendToken) {
        _verificationId = verificationId;
        _resendToken = resendToken;
        _isLoading = false;
        notifyListeners();
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
        _isLoading = false;
        notifyListeners();
      },
      timeout: const Duration(seconds: 60),
      forceResendingToken: _resendToken,
    );
  }

  Future<void> signInWithPhoneOTP(String smsCode) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );
      await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Google Sign-In Methods
  Future<void> signInWithGoogle() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        _errorMessage = 'Google sign-in cancelled';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Google sign-in failed: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Clear verification data
  void clearVerificationData() {
    _verificationId = null;
    _resendToken = null;
    _errorMessage = null;
    notifyListeners();
  }

  // Firestore User Profile Management
  Future<void> _createUserProfileIfNeeded(User firebaseUser) async {
    try {
      final firestoreService = FirestoreService();
      final profileExists = await firestoreService.userProfileExists(firebaseUser.uid);

      if (!profileExists) {
        // Create new user profile
        final userModel = user_model.UserModel.fromFirebase(firebaseUser);
        await firestoreService.createUserProfile(userModel);
      }
    } catch (e) {
      // Log error but don't block authentication
      print('Error creating user profile: $e');
    }
  }

  // Enhanced authentication methods with profile creation
  Future<void> signInWithEmailAndPasswordWithProfile(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _auth.signInWithEmailAndPassword(email: email, password: password);
      if (result.user != null) {
        await _createUserProfileIfNeeded(result.user!);
      }
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> registerWithEmailAndPasswordWithProfile(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      if (result.user != null) {
        await _createUserProfileIfNeeded(result.user!);
      }
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signInWithGoogleWithProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        _errorMessage = 'Google sign-in cancelled';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth.signInWithCredential(credential);
      if (result.user != null) {
        await _createUserProfileIfNeeded(result.user!);
      }
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Google sign-in failed: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signInWithPhoneOTPWithProfile(String smsCode) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );
      final result = await _auth.signInWithCredential(credential);
      if (result.user != null) {
        await _createUserProfileIfNeeded(result.user!);
      }
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Profile completion check
  Future<bool> isUserProfileComplete() async {
    if (_user == null) return false;

    try {
      final firestoreService = FirestoreService();
      return await firestoreService.isProfileComplete(_user!.uid);
    } catch (e) {
      print('Error checking profile completion: $e');
      return false;
    }
  }

  // Get user profile data
  Future<user_model.UserModel?> getUserProfile() async {
    if (_user == null) return null;

    try {
      final firestoreService = FirestoreService();
      return await firestoreService.getUserProfile(_user!.uid);
    } catch (e) {
      print('Error getting user profile: $e');
      return null;
    }
  }
}
