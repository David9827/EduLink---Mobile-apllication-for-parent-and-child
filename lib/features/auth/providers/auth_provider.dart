import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/services/api_client.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service}) : _service = service ?? AuthService();

  final AuthService _service;

  User? _currentUser;
  bool _isLoading = false;
  bool _isInitialized = false;
  bool _isAuthenticated = false;
  String? _error;

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get isAuthenticated => _isAuthenticated;
  String? get error => _error;

  Future<void> restoreSession() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _service.clearStoredSession();
      _currentUser = null;
      _isAuthenticated = false;
    } finally {
      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _error = null;

    try {
      final user = await _service.signIn(email, password);
      if (user == null) {
        _error = 'Invalid credentials';
        _setLoading(false);
        return false;
      }

      _currentUser = user;
      _isAuthenticated = true;
      _setLoading(false);
      return true;
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
      _setLoading(false);
      return false;
    } catch (error) {
      _error = 'Unexpected error: $error';
      _setLoading(false);
      return false;
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    _error = null;
    _currentUser = null;
    _isAuthenticated = false;
    notifyListeners();
    try {
      await _service.signOut().timeout(const Duration(seconds: 8));
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } on TimeoutException {
      _error = 'Logout timeout';
    } catch (error) {
      _error = 'Unexpected error: $error';
    } finally {
      _currentUser = null;
      _isAuthenticated = false;
      _setLoading(false);
    }
  }

  void forceLocalSignOut() {
    _currentUser = null;
    _isAuthenticated = false;
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    _setLoading(true);
    _error = null;

    try {
      await _service.signUp(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
      );
      _setLoading(false);
      return true;
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
      _setLoading(false);
      return false;
    } catch (error) {
      _error = 'Unexpected error: $error';
      _setLoading(false);
      return false;
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
