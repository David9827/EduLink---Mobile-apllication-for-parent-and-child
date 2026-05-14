import 'package:flutter/material.dart';

import '../../../core/services/api_client.dart';
import '../models/robot.dart';
import '../services/robot_service.dart';

class RobotsProvider extends ChangeNotifier {
  RobotsProvider({RobotService? service}) : _service = service ?? RobotService();

  final RobotService _service;

  List<Robot> _robots = const [];
  String? _selectedRobotId;
  bool _isLoading = false;
  String? _error;

  List<Robot> get robots => _robots;
  String? get selectedRobotId => _selectedRobotId;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadRobots() async {
    _setLoading(true);
    _error = null;

    try {
      _robots = await _service.fetchMyRobots();
      if (_robots.isNotEmpty) {
        final stillValid = _selectedRobotId != null &&
            _robots.any((robot) => robot.id == _selectedRobotId);
        if (!stillValid) {
          _selectedRobotId = _robots.first.id;
        }
      } else {
        _selectedRobotId = null;
      }
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Unexpected error: $error';
    }

    _setLoading(false);
  }

  Future<void> createRobot({
    required String name,
    required String deviceKey,
    required String? imgUrl,
    required int volume,
  }) async {
    await _service.createRobot(
      name: name,
      deviceKey: deviceKey,
      imgUrl: imgUrl,
      volume: volume,
    );
    await loadRobots();
  }

  void selectRobot(Robot robot) {
    if (robot.id.isEmpty || robot.id == _selectedRobotId) return;
    _selectedRobotId = robot.id;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
