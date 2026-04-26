import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import 'load_state.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._authService);

  final AuthService _authService;

  LoadState _loadState = LoadState.initial;
  bool _isInitialized = false;
  Future<void>? _initFuture;
  String? _errorMessage;
  String? _token;
  UserModel? _user;

  LoadState get loadState => _loadState;
  bool get isLoading => _loadState == LoadState.loading;
  bool get isInitialized => _isInitialized;
  bool get isAuthenticated =>
      _loadState == LoadState.authenticated &&
      _token != null &&
      _token!.isNotEmpty &&
      _user != null;
  String? get errorMessage => _errorMessage;
  String? get token => _token;
  UserModel? get user => _user;

  Future<void> initAuth() {
    if (_isInitialized) {
      return Future.value();
    }

    final runningInit = _initFuture;
    if (runningInit != null) {
      return runningInit;
    }

    _initFuture = _runInitAuth();
    return _initFuture!;
  }

  Future<void> _runInitAuth() async {
    _setLoading();

    try {
      final savedToken = await _authService.getSavedToken();

      if (savedToken == null || savedToken.isEmpty) {
        _setUnauthenticated();
        return;
      }

      final result = await _authService.getCurrentUser(token: savedToken);

      if (result.success && result.data is UserModel) {
        _token = savedToken;
        _user = result.data as UserModel;
        _errorMessage = null;
        _loadState = LoadState.authenticated;
        return;
      }

      if (result.isUnauthorized) {
        await _authService.deleteToken();
        _setUnauthenticated(message: result.message);
        return;
      }

      _clearLocalSession();
      _errorMessage = result.message;
      _loadState = LoadState.error;
    } catch (_) {
      _clearLocalSession();
      _errorMessage = 'Terjadi kesalahan';
      _loadState = LoadState.error;
    } finally {
      _isInitialized = true;
      _initFuture = null;
      notifyListeners();
    }
  }

  Future<bool> login({required String email, required String password}) async {
    _setLoading();

    final result = await _authService.login(email, password);
    return _completeAuth(result);
  }

  Future<bool> register({
    required String email,
    required String password,
  }) async {
    _setLoading();

    final result = await _authService.register(email, password);
    return _completeAuth(result);
  }

  Future<void> logout() async {
    await _authService.logout();
    _setUnauthenticated();
    _isInitialized = true;
    notifyListeners();
  }

  bool _completeAuth(AuthResult result) {
    if (result.success && result.data is AuthSession) {
      final session = result.data as AuthSession;
      _token = session.token;
      _user = session.user;
      _errorMessage = null;
      _loadState = LoadState.authenticated;
      _isInitialized = true;
      notifyListeners();
      return true;
    }

    _clearLocalSession();
    _errorMessage = result.message;
    _loadState = LoadState.error;
    _isInitialized = true;
    notifyListeners();
    return false;
  }

  void _setLoading() {
    _loadState = LoadState.loading;
    _errorMessage = null;
    notifyListeners();
  }

  void _setUnauthenticated({String? message}) {
    _clearLocalSession();
    _errorMessage = message;
    _loadState = LoadState.unauthenticated;
  }

  void _clearLocalSession() {
    _token = null;
    _user = null;
  }
}
