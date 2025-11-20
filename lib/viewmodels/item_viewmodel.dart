import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

enum ItemAddStatus { idle, loading, success, error }

class ItemViewModel extends ChangeNotifier {
  ItemAddStatus status = ItemAddStatus.idle;
  String? errorMessage;

  Future<bool> addItem({
    required String name,
    required String category,
    required String stock,
    required String description,
    String? imageUrl,
  }) async {
    status = ItemAddStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final DatabaseReference ref =
          FirebaseDatabase.instance.ref('items').push();
      await ref.set({
        'name': name,
        'category': category,
        'stock': stock,
        'description': description,
        'imageUrl': imageUrl ?? '',
        'createdAt': DateTime.now().toIso8601String(),
      });
      status = ItemAddStatus.success;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Failed to add item';
      status = ItemAddStatus.error;
      notifyListeners();
      return false;
    }
  }

  void reset() {
    status = ItemAddStatus.idle;
    errorMessage = null;
    notifyListeners();
  }

  Future<String?> uploadImage(File imageFile) async {
    try {
      final fileName = DateTime.now().millisecondsSinceEpoch.toString();
      final ref = FirebaseStorage.instance.ref().child(
        'item_images/$fileName.jpg',
      );
      final uploadTask = await ref.putFile(imageFile);
      final url = await ref.getDownloadURL();
      return url;
    } catch (e) {
      errorMessage = 'Failed to upload image';
      notifyListeners();
      print('[DEBUG] uploadImage error: ' + e.toString());
      return null;
    }
  }

  Future<bool> updateItem({
    required String id,
    required String name,
    required String category,
    required String stock,
    required String description,
    String? imageUrl,
  }) async {
    try {
      final ref = FirebaseDatabase.instance.ref('items/$id');
      await ref.update({
        'name': name,
        'category': category,
        'stock': stock,
        'description': description,
        if (imageUrl != null) 'imageUrl': imageUrl,
        'updatedAt': ServerValue.timestamp,
      });
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    }
  }

  Future<bool> deleteItem(String id) async {
    try {
      final ref = FirebaseDatabase.instance.ref('items/$id');
      await ref.remove();
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    }
  }
}

Future<String?> uploadImageToImgur(File imageFile) async {
  const String clientId = '638a76269d7ea09';
  final bytes = await imageFile.readAsBytes();
  final base64Image = base64Encode(bytes);

  final response = await http.post(
    Uri.parse('https://api.imgur.com/3/image'),
    headers: {'Authorization': 'Client-ID $clientId'},
    body: {'image': base64Image, 'type': 'base64'},
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    return data['data']['link']; // This is the public image URL
  } else {
    print('Imgur upload failed: ${response.body}');
    return null;
  }
}
