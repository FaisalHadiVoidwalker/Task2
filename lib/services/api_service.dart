import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() {
    if (statusCode == null) {
      return message;
    }

    return '$message ($statusCode)';
  }
}

class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.1.10:3000/api',
  );
  static const Duration timeout = Duration(seconds: 30);

  final http.Client _client;

  Future<dynamic> get(String path, {String? token, String? logTag}) async {
    final uri = _buildUri(path);
    _logRequest(logTag, uri);

    try {
      final response = await _client
          .get(uri, headers: _headers(token: token))
          .timeout(timeout);

      _logStatus(logTag, response.statusCode);
      return _decodeResponse(response);
    } catch (error) {
      _logError(logTag, error);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
    String? logTag,
  }) async {
    final uri = _buildUri(path);
    _logRequest(logTag, uri);

    try {
      final response = await _client
          .post(
            uri,
            headers: _headers(token: token),
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(timeout);

      _logStatus(logTag, response.statusCode);
      final decodedBody = _decodeResponse(response);

      if (decodedBody is Map<String, dynamic>) {
        return decodedBody;
      }

      if (decodedBody is Map) {
        return Map<String, dynamic>.from(decodedBody);
      }

      throw const FormatException('Format response tidak valid.');
    } catch (error) {
      _logError(logTag, error);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    String? token,
    String? logTag,
  }) async {
    final uri = _buildUri(path);
    _logRequest(logTag, uri);

    try {
      final response = await _client
          .put(
            uri,
            headers: _headers(token: token),
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(timeout);

      _logStatus(logTag, response.statusCode);
      final decodedBody = _decodeResponse(response);

      if (decodedBody is Map<String, dynamic>) {
        return decodedBody;
      }

      if (decodedBody is Map) {
        return Map<String, dynamic>.from(decodedBody);
      }

      throw const FormatException('Format response tidak valid.');
    } catch (error) {
      _logError(logTag, error);
      rethrow;
    }
  }

  void close() {
    _client.close();
  }

  Uri _buildUri(String path) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$normalizedPath');
  }

  Map<String, String> _headers({String? token}) {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  dynamic _decodeResponse(http.Response response) {
    final statusCode = response.statusCode;
    final body = _decodeBody(response.body);

    if (statusCode < 200 || statusCode >= 300) {
      throw ApiException(
        _extractErrorMessage(body) ?? 'Request gagal.',
        statusCode: statusCode,
      );
    }

    return body;
  }

  dynamic _decodeBody(String source) {
    if (source.isEmpty) {
      return null;
    }

    try {
      return jsonDecode(source);
    } on FormatException {
      return source;
    }
  }

  String? _extractErrorMessage(dynamic body) {
    if (body is Map<String, dynamic>) {
      return (body['message'] ?? body['error'])?.toString();
    }

    if (body is String && body.isNotEmpty) {
      return body;
    }

    return null;
  }

  void _logRequest(String? tag, Uri url) {
    return;
  }

  void _logStatus(String? tag, int statusCode) {
    return;
  }

  void _logError(String? tag, Object error) {
    return;
  }
}
