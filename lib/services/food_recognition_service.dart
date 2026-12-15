import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class FoodRecognitionService {
  // Android emulator: use http://10.0.2.2:8000
  // Windows desktop: use http://127.0.0.1:8000
  // Physical phone: use your computer's local IP address.
  static const String baseUrl = 'https://diet-app-dpha.onrender.com';

  Future<Map<String, dynamic>> recognizeFood(File imageFile) async {
    try {
      final uri = Uri.parse('$baseUrl/recognize-food');

      final request = http.MultipartRequest('POST', uri);

      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
        ),
      );

      final streamedResponse = await request.send();

      final response = await http.Response.fromStream(streamedResponse);

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return responseData['food'] as Map<String, dynamic>;
      }

      throw Exception(
        responseData['detail'] ?? 'Food recognition failed.',
      );
    } catch (e) {
      throw Exception('Unable to recognise food: $e');
    }
  }
}