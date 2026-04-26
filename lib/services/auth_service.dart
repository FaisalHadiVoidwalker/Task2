import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/auth_response.dart';
import '../models/user_model.dart';
import '../utils/secure_storage.dart';
import 'api_service.dart';

class AuthResult {
  const AuthResult({
    required this.success,
    this.message,
    this.data,
    this.statusCode,
  });

  final bool success;
  final String? message;
  final dynamic data;
  final int? statusCode;

  factory AuthResult.success(dynamic data) {
    return AuthResult(success: true, data: data);
  }

  factory AuthResult.failure(String message, {int? statusCode}) {
    return AuthResult(success: false, message: message, statusCode: statusCode);
  }

  bool get isUnauthorized => statusCode == 401;
}

class AuthSession {
  const AuthSession({required this.token, required this.user});

  final String token;
  final UserModel user;
}

enum _AuthRequestContext { login, protected, general }

class AuthService {
  const AuthService(this._apiService, this._secureStorage);

  final ApiService _apiService;
  final SecureStorage _secureStorage;

  Future<AuthResult> login(String email, String password) async {
    return _authenticate(
      path: '/auth/login',
      email: email,
      password: password,
      context: _AuthRequestContext.login,
    );
  }

  Future<AuthResult> register(String email, String password) async {
    return _authenticate(
      path: '/auth/register',
      email: email,
      password: password,
      context: _AuthRequestContext.general,
    );
  }

  Future<AuthResult> getCurrentUser({String? token}) async {
    final authToken = token ?? await _secureStorage.getToken();

    if (authToken == null || authToken.isEmpty) {
      return AuthResult.failure(
        'Sesi berakhir. Silakan login kembali.',
        statusCode: 401,
      );
    }

    try {
      final response = await _apiService.get(
        '/auth/me',
        token: authToken,
        logTag: 'AUTH',
      );

      return AuthResult.success(_extractUser(response));
    } catch (error) {
      return AuthResult.failure(
        _resolveErrorMessage(error, _AuthRequestContext.protected),
        statusCode: _resolveStatusCode(error),
      );
    }
  }

  Future<void> logout() async {
    await _secureStorage.deleteToken();
  }

  Future<String?> getSavedToken() {
    return _secureStorage.getToken();
  }

  Future<void> saveToken(String token) {
    return _secureStorage.saveToken(token);
  }

  Future<void> deleteToken() {
    return _secureStorage.deleteToken();
  }

  Future<AuthResult> _authenticate({
    required String path,
    required String email,
    required String password,
    required _AuthRequestContext context,
  }) async {
    try {
      final response = await _apiService.post(
        path,
        body: {'email': email, 'password': password},
        logTag: 'AUTH',
      );

      final authResponse = AuthResponse.fromJson(response);
      final user =
          authResponse.user ?? await _fetchUserOrThrow(authResponse.token);

      await _secureStorage.saveToken(authResponse.token);

      return AuthResult.success(
        AuthSession(token: authResponse.token, user: user),
      );
    } catch (error) {
      await _secureStorage.deleteToken();

      return AuthResult.failure(
        _resolveErrorMessage(error, context),
        statusCode: _resolveStatusCode(error),
      );
    }
  }

  Future<UserModel> _fetchUserOrThrow(String token) async {
    final result = await getCurrentUser(token: token);

    if (result.success && result.data is UserModel) {
      return result.data as UserModel;
    }

    throw ApiException(
      result.message ?? 'Terjadi kesalahan',
      statusCode: result.statusCode,
    );
  }

  UserModel _extractUser(dynamic response) {
    if (response is Map<String, dynamic>) {
      final user = response['user'] ?? response['data'];

      if (user is Map<String, dynamic>) {
        return UserModel.fromJson(user);
      }

      if (user is Map) {
        return UserModel.fromJson(Map<String, dynamic>.from(user));
      }

      return UserModel.fromJson(response);
    }

    if (response is Map) {
      return UserModel.fromJson(Map<String, dynamic>.from(response));
    }

    throw const FormatException('Format data user tidak valid.');
  }

  int? _resolveStatusCode(Object error) {
    if (error is ApiException) {
      return error.statusCode;
    }

    return null;
  }

  String _resolveErrorMessage(Object error, _AuthRequestContext context) {
    if (error is TimeoutException) {
      return 'Server tidak merespon';
    }

    if (error is SocketException || error is http.ClientException) {
      return 'Tidak bisa terhubung ke server';
    }

    if (error is ApiException) {
      if (error.statusCode == 401) {
        return switch (context) {
          _AuthRequestContext.login => 'Email atau password salah',
          _AuthRequestContext.protected =>
            'Sesi berakhir. Silakan login kembali.',
          _AuthRequestContext.general => 'Terjadi kesalahan',
        };
      }

      return error.message;
    }

    return 'Terjadi kesalahan';
  }
}
