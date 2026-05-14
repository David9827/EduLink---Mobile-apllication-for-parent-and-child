import '../../../core/services/api_client.dart';
import '../models/robot.dart';

class RobotService {
  RobotService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<Robot>> fetchMyRobots() async {
    final response = await _client.getJson('/users/me/robots', withAuth: true);
    final data = response['data'];
    dynamic raw;
    if (data is Map<String, dynamic>) {
      raw = data['items'] ?? data['robots'] ?? data['data'];
    } else {
      raw = response['items'] ?? response['robots'] ?? response['data'] ?? response;
    }

    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(Robot.fromJson)
          .toList();
    }
    return const [];
  }

  Future<void> createRobot({
    required String name,
    required String deviceKey,
    required String? imgUrl,
    required int volume,
  }) async {
    await _client.postJson('/users/me/robots', {
      'name': name,
      'deviceKey': deviceKey,
      'imgUrl': imgUrl,
      'volume': volume,
    }, withAuth: true);
  }
}
