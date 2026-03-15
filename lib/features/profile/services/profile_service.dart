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

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _client.patchJson(
      '/users/me/password',
      {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
      withAuth: true,
    );
  }
}
