import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class QuizApi {
  static Uri uri(String path) => Uri.parse('$apiBaseUrl$path');

  static Future<http.Response> _send(
    Future<http.Response> Function() request,
  ) async {
    try {
      return await request();
    } on TimeoutException {
      throw const ApiException(
        'The server is taking too long to respond. Please try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Unable to connect to ExamPrep. Check your internet connection and try again.',
      );
    } catch (_) {
      throw const ApiException(
        'Unable to connect to ExamPrep right now. Please try again.',
      );
    }
  }

  static dynamic _decode(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } on FormatException {
      throw const ApiException(
        'The server returned an unexpected response. Please try again later.',
      );
    }
  }

  static ApiException _responseError(int statusCode, dynamic data) {
    if (statusCode >= 500) {
      return const ApiException(
        'The ExamPrep server is temporarily unavailable. Please try again later.',
      );
    }
    final serverMessage = data is Map ? data['message'] ?? data['error'] : null;
    if (serverMessage is String && serverMessage.trim().isNotEmpty) {
      return ApiException(serverMessage.trim());
    }
    return switch (statusCode) {
      401 => const ApiException('Please sign in again to continue.'),
      403 => const ApiException('You do not have permission to do that.'),
      404 => const ApiException('That service is not available right now.'),
      429 => const ApiException('Too many requests. Please wait and try again.'),
      _ => const ApiException(
        'Your request could not be completed. Please try again.',
      ),
    };
  }

  static String userMessage(Object error) {
    if (error is ApiException) return error.message;
    final text = error.toString().replaceFirst('Exception: ', '').trim();
    const safeLocalErrors = {
      'The question service returned no questions.',
      'The server did not create a paid quiz session. Please try again.',
      'Please sign in again to save your result.',
      'No more questions are available for this topic.',
    };
    return safeLocalErrors.contains(text)
        ? text
        : 'Something went wrong. Please try again.';
  }

  static Future<String?> _token() async =>
      (await SharedPreferences.getInstance()).getString('token');

  static Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final token = await _token();
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    final response = await _send(() => http
        .post(
          uri(path),
          headers: headers,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 45)));
    final data = _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _responseError(response.statusCode, data);
    }
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ApiException(
      'The server returned an unexpected response. Please try again later.',
    );
  }

  static Future<dynamic> get(String path) async {
    final token = await _token();
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    final response = await _send(() => http
        .get(uri(path), headers: headers)
        .timeout(const Duration(seconds: 30)));
    final data = _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _responseError(response.statusCode, data);
    }
    return data;
  }

  static Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> body,
  ) async {
    final token = await _token();
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    final response = await _send(() => http
        .put(uri(path), headers: headers, body: jsonEncode(body))
        .timeout(const Duration(seconds: 30)));
    final data = _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _responseError(response.statusCode, data);
    }
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ApiException(
      'The server returned an unexpected response. Please try again later.',
    );
  }
}
