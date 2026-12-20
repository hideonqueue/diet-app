import 'dart:async';
import 'dart:convert';

import 'package:diet_app/services/food_recognition_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Request _request() => http.Request('POST', Uri.parse('https://example.com/recognize-food'));

FoodRecognitionService _serviceReplying(int status, String body) =>
    FoodRecognitionService(client: MockClient((_) async => http.Response(body, status)));

void main() {
  test('returns the food from a normal reply', () async {
    final service = _serviceReplying(
        200, jsonEncode({'success': true, 'food': {'food_name': 'Chicken rice', 'confidence': 0.9}}));
    final food = await service.send(_request());
    expect(food['food_name'], 'Chicken rice');
  });

  test('an HTML error page (Render 502) gives a clear message, not a FormatException', () async {
    final service = _serviceReplying(502, '<!DOCTYPE html><html><body>Bad Gateway</body></html>');
    await expectLater(
      service.send(_request()),
      throwsA(isA<FoodRecognitionException>()
          .having((e) => e.message, 'message', contains('error 502'))),
    );
  });

  test('the server\'s own error detail is shown', () async {
    final service = _serviceReplying(400, jsonEncode({'detail': 'Uploaded image is empty.'}));
    await expectLater(
      service.send(_request()),
      throwsA(isA<FoodRecognitionException>()
          .having((e) => e.message, 'message', 'Uploaded image is empty.')),
    );
  });

  test('a 200 reply without a food is reported', () async {
    final service = _serviceReplying(200, 'not json');
    await expectLater(service.send(_request()), throwsA(isA<FoodRecognitionException>()));
  });

  test('a server that never answers times out', () async {
    final service = FoodRecognitionService(
      client: MockClient((_) => Completer<http.Response>().future),
      timeout: const Duration(milliseconds: 50),
    );
    await expectLater(
      service.send(_request()),
      throwsA(isA<FoodRecognitionException>()
          .having((e) => e.message, 'message', contains('too long'))),
    );
  });
}
