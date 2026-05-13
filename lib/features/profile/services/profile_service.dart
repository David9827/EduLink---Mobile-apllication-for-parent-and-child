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

  Future<Profile?> updateProfile({
    required String fullName,
    required String email,
    required String phone,
    required String role,
    required String bio,
    required bool active,
  }) async {
    final response = await _client.patchJson(
      '/users/me',
      <String, dynamic>{
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'role': role,
        'bio': bio,
        'active': active,
      },
      withAuth: true,
    );

    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return Profile.fromJson(data);
    }
    if (response.isNotEmpty && response['id'] != null) {
      return Profile.fromJson(response);
    }
    return null;
  }
}
