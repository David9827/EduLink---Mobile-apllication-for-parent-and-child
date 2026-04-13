import 'package:flutter/material.dart';

import '../../../core/services/api_client.dart';
import '../models/profile.dart';
import '../services/profile_service.dart';

class ProfilesProvider extends ChangeNotifier {
  ProfilesProvider({ProfileService? service}) : _service = service ?? ProfileService();

  final ProfileService _service;

  Profile? _profile;
  bool _isLoading = false;
  String? _error;

  Profile? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchProfile() async {
    if (_isLoading) return;
    _setLoading(true);
    _error = null;

    try {
      final data = await _service.fetchProfile();
      if (data == null) {
        _error = 'Profile not found';
      } else {
        _profile = data;
      }
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Unexpected error: $error';
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
