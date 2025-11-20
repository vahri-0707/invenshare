import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;

class ImgurService {
  // Imgur API client ID - you should replace this with your own client ID
  // from https://api.imgur.com/oauth2/addclient
  static const String clientId = '546c25a59c58ad7'; // Replace with your Imgur client ID if needed
  static const String apiUrl = 'https://api.imgur.com/3/image';
  
  // Upload an image file to Imgur and return the direct image URL
  Future<String> uploadImage(File imageFile) async {
    try {
      // Read file as bytes
      final List<int> imageBytes = await imageFile.readAsBytes();
      final String base64Image = base64Encode(imageBytes);
      
      // Prepare the request
      final http.Response response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Authorization': 'Client-ID $clientId',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'image': base64Image,
          'type': 'base64',
          'name': path.basename(imageFile.path),
        }),
      );
      
      // Check response
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          final String imageUrl = responseData['data']['link'];
          debugPrint('ImgurService: Image uploaded successfully: $imageUrl');
          return imageUrl;
        } else {
          throw Exception('Failed to upload image: ${responseData['data']['error']}');
        }
      } else {
        throw Exception('Failed to upload image: HTTP ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('ImgurService: Error uploading image: $e');
      throw Exception('Failed to upload image: ${e.toString()}');
    }
  }
  
  // Delete an image from Imgur by deleteHash
  // Note: This requires storing the deleteHash when uploading
  Future<bool> deleteImage(String deleteHash) async {
    try {
      final http.Response response = await http.delete(
        Uri.parse('$apiUrl/$deleteHash'),
        headers: {
          'Authorization': 'Client-ID $clientId',
        },
      );
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          debugPrint('ImgurService: Image deleted successfully');
          return true;
        }
      }
      return false;
    } catch (e) {
      debugPrint('ImgurService: Error deleting image: $e');
      return false;
    }
  }
}