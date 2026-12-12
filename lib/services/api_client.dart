import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.errors,
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>>? errors;

  String? firstFieldError(String field) {
    final list = errors?[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  static const String _envApiUrl = String.fromEnvironment('API_URL');
  static VoidCallback? onAuthExpired;

  static String get baseUrl {
    if (_envApiUrl.isNotEmpty) return _envApiUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://localhost:8000/api';
  }

  static String? resolveMediaUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return url
          .replaceFirst('://localhost', '://10.0.2.2')
          .replaceFirst('://127.0.0.1', '://10.0.2.2');
    }
    return url;
  }

  static Future<dynamic> get(String path) => _request('GET', path);

  static Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      _request('POST', path, body: body);

  static Future<dynamic> put(String path, {Map<String, dynamic>? body}) =>
      _request('PUT', path, body: body);

  static Future<dynamic> patch(String path, {Map<String, dynamic>? body}) =>
      _request('PATCH', path, body: body);

  static Future<dynamic> delete(String path) => _request('DELETE', path);

  static Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    String? fileField,
    String? filePath,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    final uri = Uri.parse('$baseUrl$path');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.fields.addAll(fields);

    if (fileField != null) {
      if (fileBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            fileField,
            fileBytes,
            filename: fileName ?? 'photo.jpg',
          ),
        );
      } else if (filePath != null && filePath.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath(fileField, filePath),
        );
      }
    }

    http.StreamedResponse streamed;
    try {
      streamed = await request.send();
    } catch (_) {
      throw ApiException(
        message:
            'Tidak dapat terhubung ke server. Pastikan backend Laravel sedang berjalan.',
      );
    }

    final response = await http.Response.fromStream(streamed);
    return _handleResponse(response, hadToken: token != null && token.isNotEmpty);
  }

  static Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    final uri = Uri.parse('$baseUrl$path');
    final encodedBody = body != null ? jsonEncode(body) : null;

    http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers);
        case 'POST':
          response = await http.post(uri, headers: headers, body: encodedBody);
        case 'PUT':
          response = await http.put(uri, headers: headers, body: encodedBody);
        case 'PATCH':
          response = await http.patch(uri, headers: headers, body: encodedBody);
        case 'DELETE':
          response = await http.delete(uri, headers: headers);
        default:
          throw ApiException(message: 'Metode HTTP tidak didukung.');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        message:
            'Tidak dapat terhubung ke server. Pastikan backend Laravel sedang berjalan.',
      );
    }

    return _handleResponse(response, hadToken: token != null && token.isNotEmpty);
  }

  static Future<dynamic> _handleResponse(
    http.Response response, {
    required bool hadToken,
  }) async {
    dynamic data;
    try {
      data = response.body.isNotEmpty ? jsonDecode(response.body) : null;
    } catch (_) {
      data = null;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 && hadToken) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('access_token');
        await prefs.remove('user');
        onAuthExpired?.call();
      }

      Map<String, List<String>>? fieldErrors;
      String validationMessage = '';

      if (data is Map<String, dynamic> && data['errors'] is Map) {
        fieldErrors = {};
        final rawErrors = data['errors'] as Map;
        for (final entry in rawErrors.entries) {
          final key = entry.key.toString();
          final value = entry.value;
          if (value is List) {
            fieldErrors[key] = value.map((e) => e.toString()).toList();
          } else if (value != null) {
            fieldErrors[key] = [value.toString()];
          }
        }
        validationMessage =
            fieldErrors.values.expand((list) => list).join(' ');
      }

      final serverMessage =
          data is Map<String, dynamic> ? data['message']?.toString() : null;
      final message = validationMessage.isNotEmpty
          ? validationMessage
          : (serverMessage != null && serverMessage.isNotEmpty
              ? serverMessage
              : 'Request gagal dengan status ${response.statusCode}');

      throw ApiException(
        message: message,
        statusCode: response.statusCode,
        errors: fieldErrors,
      );
    }

    return data;
  }

  static String formatErrorMessage(
    Object error, {
    required String fallback,
  }) {
    if (error is ApiException) {
      if (error.statusCode == 403) {
        return 'Kamu tidak punya akses ke halaman ini';
      }
      if (error.statusCode == 404) {
        return 'Data tidak ditemukan';
      }
      return error.message;
    }
    return fallback;
  }
}
