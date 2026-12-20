import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/ai_results.dart';

/// A food recognition failure, with a message that can be shown to the user.
class FoodRecognitionException implements Exception {
  const FoodRecognitionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Talks to the app's AI backend: photo recognition, comparing dish
/// varieties and understanding a spoken meal.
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

  /// Asks the AI for the common Singapore varieties of [dish] with their
  /// nutrition. [candidates] are the app's food names, so known varieties
  /// can be linked. Only the restrictions are sent, never who the user is.
  Future<VarietyComparison> compareVarieties(
    String dish, {
    List<String> candidates = const [],
    List<String> allergens = const [],
    String? diet,
    List<String> conditions = const [],
  }) async {
    final data = await sendForJson(_jsonRequest('/compare-varieties', {
      'dish': dish,
      'candidates': candidates,
      'allergens': allergens,
      'diet': diet,
      'conditions': conditions,
    }));
    return VarietyComparison.fromJson(data);
  }

  /// Turns what the user said (or typed) into foods and servings.
  Future<ParsedMeal> parseMeal(String text,
      {List<String> candidates = const []}) async {
    final data = await sendForJson(
        _jsonRequest('/parse-meal', {'text': text, 'candidates': candidates}));
    return ParsedMeal.fromJson(data);
  }

  http.Request _jsonRequest(String path, Map<String, Object?> body) =>
      http.Request('POST', Uri.parse('$baseUrl$path'))
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body);

  /// Sends [request] and reads the recognised food from the reply. Split out
  /// so tests can call it without a real image file.
  Future<Map<String, dynamic>> send(http.BaseRequest request) async {
    final data = await sendForJson(request);
    final food = data['food'];
    if (food is Map<String, dynamic>) return food;
    throw const FoodRecognitionException(_unreadableMessage);
  }

  /// Sends [request] and returns the JSON reply, or throws a
  /// [FoodRecognitionException] with a message for the user.
  Future<Map<String, dynamic>> sendForJson(http.BaseRequest request) async {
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
      if (data is Map<String, dynamic>) return data;
      throw const FoodRecognitionException(_unreadableMessage);
    }
    if (response.statusCode == 404) {
      // An older backend that doesn't have this feature yet.
      throw const FoodRecognitionException(
        'The AI server does not support this yet. It may need to be updated.',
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

  static const _unreadableMessage =
      'The food recognition server sent back an answer the app could not read.';

  static const _offlineMessage =
      'Could not reach the food recognition server. '
      'Check your internet connection and try again.';
}
