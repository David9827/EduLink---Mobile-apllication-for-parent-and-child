import '../../../core/services/api_client.dart';
import '../models/profile.dart';

class ProfileService {
  ProfileService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<Profile?> fetchProfile() async {
    final response = await _client.getJson('/users/me', withAuth: true);
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return Profile.fromJson(data);
    }
    return null;
  }
}
