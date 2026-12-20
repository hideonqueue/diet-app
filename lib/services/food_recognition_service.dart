import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// A food recognition failure, with a message that can be shown to the user.
class FoodRecognitionException implements Exception {
  const FoodRecognitionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class FoodRecognitionService {
  FoodRecognitionService({this.client, this.timeout = defaultTimeout});

  // Android emulator: use http://10.0.2.2:8000
  // Windows desktop: use http://127.0.0.1:8000
  // Physical phone: use your computer's local IP address.
  static const String baseUrl = 'https://diet-app-dpha.onrender.com';

  /// Render's free plan puts the server to sleep when idle, and the first
  /// request after that can take up to about a minute while it wakes up.
  static const Duration defaultTimeout = Duration(seconds: 90);

  /// Tests pass a fake client. null = a normal HTTP connection.
  final http.Client? client;
  final Duration timeout;

  Future<Map<String, dynamic>> recognizeFood(File imageFile) async {
    final uri = Uri.parse('$baseUrl/recognize-food');
    final request = http.MultipartRequest('POST', uri)
      ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));
    return send(request);
  }

  /// Sends [request] and reads the reply. Split out so tests can call it
  /// without a real image file.
  Future<Map<String, dynamic>> send(http.BaseRequest request) async {
    final http.Response response;
    try {
      final client = this.client;
      final streamed =
          await (client == null ? request.send() : client.send(request))
              .timeout(timeout);
      response = await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const FoodRecognitionException(
        'The food recognition server took too long to answer. '
        'It may have been asleep. Please try again in a moment.',
      );
    } on SocketException {
      throw const FoodRecognitionException(_offlineMessage);
    } on http.ClientException {
      throw const FoodRecognitionException(_offlineMessage);
    }

    // When the server is down or restarting, Render answers with an HTML
    // error page (for example a 502), not JSON. Don't try to read that as JSON.
    Object? data;
    try {
      data = jsonDecode(response.body);
    } on FormatException {
      data = null;
    }

    if (response.statusCode == 200) {
      final food = data is Map<String, dynamic> ? data['food'] : null;
      if (food is Map<String, dynamic>) return food;
      throw const FoodRecognitionException(
        'The food recognition server sent back an answer the app could not read.',
      );
    }

    final detail = data is Map<String, dynamic> ? data['detail'] : null;
    if (detail is String && detail.isNotEmpty) {
      throw FoodRecognitionException(detail);
    }
    throw FoodRecognitionException(
      'The food recognition server is not available right now '
      '(error ${response.statusCode}). Please try again in a minute.',
    );
  }

  static const _offlineMessage =
      'Could not reach the food recognition server. '
      'Check your internet connection and try again.';
}
