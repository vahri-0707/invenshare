import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  
  // Upload an image file to Firebase Storage and return the download URL
  Future<String> uploadImage(File imageFile, String folder) async {
    try {
      // Create a unique filename using UUID
      final String fileName = '${const Uuid().v4()}${path.extension(imageFile.path)}';
      final String storagePath = 'images/$folder/$fileName';
      
      // Upload the file to Firebase Storage
      final Reference storageRef = _storage.ref().child(storagePath);
      final UploadTask uploadTask = storageRef.putFile(imageFile);
      
      // Wait for the upload to complete and get the download URL
      final TaskSnapshot taskSnapshot = await uploadTask;
      final String downloadUrl = await taskSnapshot.ref.getDownloadURL();
      
      debugPrint('StorageService: Image uploaded successfully to $storagePath');
      return downloadUrl;
    } catch (e) {
      debugPrint('StorageService: Error uploading image: $e');
      throw Exception('Failed to upload image: ${e.toString()}');
    }
  }
  
  // Delete an image from Firebase Storage by URL
  Future<void> deleteImage(String imageUrl) async {
    try {
      // Extract the path from the URL
      final String filePath = Uri.decodeFull(imageUrl.replaceAll(
        RegExp(r'https://firebasestorage\.googleapis\.com/v0/b/[^/]+/o/'), ''))
        .split('?').first;
      
      // Delete the file from Firebase Storage
      await _storage.ref().child(filePath).delete();
      debugPrint('StorageService: Image deleted successfully: $filePath');
    } catch (e) {
      debugPrint('StorageService: Error deleting image: $e');
      // Don't throw an exception here to prevent app crashes when deletion fails
    }
  }
}
