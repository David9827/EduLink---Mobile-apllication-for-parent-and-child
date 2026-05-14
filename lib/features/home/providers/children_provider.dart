import 'package:flutter/material.dart';

import '../../../core/services/api_client.dart';
import '../models/child_profile.dart';
import '../services/children_service.dart';

class ChildrenProvider extends ChangeNotifier {
  ChildrenProvider({ChildrenService? service}) : _service = service ?? ChildrenService();

  final ChildrenService _service;

  List<ChildProfile> _children = const [];
  bool _isLoading = false;
  String? _error;

  List<ChildProfile> get children => _children;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadChildren() async {
    _setLoading(true);
    _error = null;

    try {
      _children = await _service.fetchChildren();
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Unexpected error: $error';
    }

    _setLoading(false);
  }

  Future<void> createChild({
    required String name,
    required String birthDate,
    required String? avatarUrl,
  }) async {
    await _service.createChild(
      name: name,
      birthDate: birthDate,
      avatarUrl: avatarUrl,
    );
    await loadChildren();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
