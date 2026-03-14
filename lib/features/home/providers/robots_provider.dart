import 'package:flutter/material.dart';

import '../../../core/services/api_client.dart';
import '../models/robot.dart';
import '../services/robot_service.dart';

class RobotsProvider extends ChangeNotifier {
  RobotsProvider({RobotService? service}) : _service = service ?? RobotService();

  final RobotService _service;

  List<Robot> _robots = const [];
  bool _isLoading = false;
  String? _error;

  List<Robot> get robots => _robots;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadRobots() async {
    _setLoading(true);
    _error = null;

    try {
      _robots = await _service.fetchMyRobots();
    } on ApiException catch (error) {
      _error = error.toString();
    } catch (error) {
      _error = 'Unexpected error: $error';
    }

    _setLoading(false);
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
