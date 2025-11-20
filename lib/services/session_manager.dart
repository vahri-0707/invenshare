import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { admin, peminjam }

class SessionManager extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  User? _user;
  bool _isLoading = true;
  UserRole? _userRole;
  String? _userName;
  String? _userNim;
  String? _userPhoneNumber;
  String? _userPhotoIdUrl;

  SessionManager() {
    _init();
  }

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  UserRole? get userRole => _userRole;
  bool get isAdmin => _userRole == UserRole.admin;
  String? get userName => _userName;
  String? get userNim => _userNim;
  String? get userPhoneNumber => _userPhoneNumber;
  String? get userPhotoIdUrl => _userPhotoIdUrl;

  void _init() {
    _auth.authStateChanges().listen((User? user) async {
      _user = user;
      if (user != null) {
        await _fetchUserRole();
      } else {
        _userRole = null;
      }
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> _fetchUserRole() async {
    try {
      final userDoc =
          await _firestore.collection('users').doc(_user!.uid).get();
      if (userDoc.exists) {
        final role = userDoc.data()?['role'] as String?;
        _userRole = role == 'admin' ? UserRole.admin : UserRole.peminjam;
        _userName = userDoc.data()?['name'] as String?;
        _userNim = userDoc.data()?['nim'] as String?;
        _userPhoneNumber = userDoc.data()?['phoneNumber'] as String?;
        _userPhotoIdUrl = userDoc.data()?['photoIdUrl'] as String?;
        print('Fetched user role: [32m[1m[4m[7m[41m$_userRole[0m');
      } else {
        // If user document doesn't exist, create it with peminjam role
        await _firestore.collection('users').doc(_user!.uid).set({
          'email': _user!.email,
          'role': 'peminjam',
          'createdAt': FieldValue.serverTimestamp(),
        });
        _userRole = UserRole.peminjam;
        _userName = null;
        _userNim = null;
        _userPhoneNumber = null;
        _userPhotoIdUrl = null;
      }
    } catch (e) {
      debugPrint('Error fetching user role: $e');
      _userRole = null;
      _userName = null;
      _userNim = null;
      _userPhoneNumber = null;
      _userPhotoIdUrl = null;
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _user = null;
      _userRole = null;
      _userName = null;
      _userNim = null;
      _userPhoneNumber = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Error signing out: $e');
      rethrow;
    }
  }

  Future<void> signIn(String email, String password) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _auth.signInWithEmailAndPassword(email: email, password: password);

      // After successful sign in, fetch user role
      await _fetchUserRole();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error signing in: $e');
      rethrow;
    }
  }
}
