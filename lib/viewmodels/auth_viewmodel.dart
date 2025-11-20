import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum AuthStatus { idle, loading, error, success }

class AuthViewModel extends ChangeNotifier {
  AuthStatus status = AuthStatus.idle;
  String? errorMessage;

  Future<Map<String, dynamic>?> login(String email, String password) async {
    status = AuthStatus.loading;
    errorMessage = null;
    notifyListeners();
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(credential.user!.uid)
              .get();
      final role = userDoc.data()?['role'] ?? 'peminjam';
      status = AuthStatus.success;
      notifyListeners();
      return {'role': role, 'user': credential.user};
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'Email tidak terdaftar';
          break;
        case 'wrong-password':
          errorMessage = 'Password yang anda masukkan salah';
          break;
        case 'invalid-email':
          errorMessage = 'Format email tidak valid';
          break;
        case 'user-disabled':
          errorMessage = 'Akun ini telah dinonaktifkan';
          break;
        case 'invalid-credential':
          errorMessage = 'Invalid email or password. Please try again.';
          break;
        default:
          errorMessage = 'Invalid email or password. Please try again.';
      }
      status = AuthStatus.error;
      notifyListeners();
    } catch (e) {
      errorMessage = 'Email atau password yang anda masukkan salah';
      status = AuthStatus.error;
      notifyListeners();
    }
    return null;
  }

  Future<bool> register(String name, String email, String password, String nim, String phoneNumber, {String? photoIdUrl}) async {
    status = AuthStatus.loading;
    errorMessage = null;
    notifyListeners();
    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);
      // Create user document with timestamp
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
            'email': email,
            'name': name,
            'nim': nim,
            'phoneNumber': phoneNumber,
            'photoIdUrl': photoIdUrl, // Add photo ID URL
            'role': 'peminjam',
            'createdAt': FieldValue.serverTimestamp(), // Add server timestamp
          });
      status = AuthStatus.success;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      errorMessage = e.message ?? 'Registration failed';
      status = AuthStatus.error;
      notifyListeners();
    } catch (e) {
      errorMessage = 'Registration failed';
      status = AuthStatus.error;
      notifyListeners();
    }
    return false;
  }

  void reset() {
    status = AuthStatus.idle;
    errorMessage = null;
    notifyListeners();
  }
}
