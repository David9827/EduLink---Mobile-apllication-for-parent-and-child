import 'package:flutter/material.dart';

import '../../../core/services/api_client.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service}) : _service = service ?? AuthService();

  final AuthService _service;

  User? _currentUser;
  bool _isLoading = false;
  String? _error;

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;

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
    try {
      await _service.signOut();
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Unexpected error: $error';
    } finally {
      _currentUser = null;
      _setLoading(false);
    }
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
