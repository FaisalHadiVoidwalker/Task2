import 'user_model.dart';

class AuthResponse {
  const AuthResponse({required this.message, required this.token, this.user});

  final String message;
  final String token;
  final UserModel? user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final token = _readToken(json, data);

    if (token == null || token.isEmpty) {
      throw const FormatException('Token tidak ditemukan pada response login.');
    }

    return AuthResponse(
      message: json['message']?.toString() ?? '',
      token: token,
      user: _readUser(json, data),
    );
  }

  static String? _readToken(Map<String, dynamic> json, dynamic data) {
    final directToken = json['token'] ?? json['accessToken'];

    if (directToken != null) {
      return directToken.toString();
    }

    if (data is Map) {
      return (data['token'] ?? data['accessToken'])?.toString();
    }

    return null;
  }

  static UserModel? _readUser(Map<String, dynamic> json, dynamic data) {
    final directUser = json['user'];

    if (directUser is Map) {
      return UserModel.fromJson(Map<String, dynamic>.from(directUser));
    }

    if (data is Map) {
      final dataUser = data['user'];

      if (dataUser is Map) {
        return UserModel.fromJson(Map<String, dynamic>.from(dataUser));
      }
    }

    return null;
  }
}
