import '../../../core/services/api_client.dart';
import '../models/child_profile.dart';

class ChildrenService {
  ChildrenService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<ChildProfile>> fetchChildren() async {
    final response = await _client.getJson('/users/me/children', withAuth: true);
    final data = response['data'];
    final raw = data is List ? data : (response['children'] ?? response['items']);
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(ChildProfile.fromJson)
          .toList();
    }
    return const [];
  }

  Future<void> createChild({
    required String name,
    required String birthDate,
    required String? avatarUrl,
  }) async {
    await _client.postJson('/users/me/children', {
      'name': name,
      'birthDate': birthDate,
      'avatarUrl': avatarUrl,
    }, withAuth: true);
  }
}
