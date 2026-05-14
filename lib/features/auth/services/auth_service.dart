import '../../../core/constants/app_constants.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/storage_service.dart';
import '../models/user.dart';

class AuthService {
  AuthService({ApiClient? client, StorageService? storage})
    : _client = client ?? ApiClient(),
      _storage = storage ?? StorageService();

  final ApiClient _client;
  final StorageService _storage;

  Future<bool> hasStoredSession() async {
    final accessToken = await _storage.readString(AppConstants.accessTokenKey);
    return accessToken != null && accessToken.isNotEmpty;
  }

  Future<User?> signIn(String email, String password) async {
    final response = await _client.postJson('/auth/login', <String, dynamic>{
      'email': email,
      'password': password,
    });

    final data = response['data'];
    final dataMap = data is Map<String, dynamic> ? data : null;

    final accessToken = dataMap?['accessToken'];
    if (accessToken is String && accessToken.isNotEmpty) {
      await _storage.writeString(AppConstants.accessTokenKey, accessToken);
    }

    final refreshToken = dataMap?['refreshToken'];
    if (refreshToken is String && refreshToken.isNotEmpty) {
      await _storage.writeString(AppConstants.refreshTokenKey, refreshToken);
    }

    final rawUser =
        dataMap?['user'] ?? response['user'] ?? response['data'] ?? response;
    if (rawUser is Map<String, dynamic>) {
      return User.fromJson(rawUser);
    }
    return null;
  }

  Future<void> signOut() async {
    try {
      await _client.postJson(
        '/auth/logout',
        <String, dynamic>{},
        withAuth: true,
      );
    } finally {
      await clearStoredSession();
    }
  }

  Future<void> clearStoredSession() async {
    await _storage.removeString(AppConstants.accessTokenKey);
    await _storage.removeString(AppConstants.refreshTokenKey);
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    await _client.postJson('/auth/register', <String, dynamic>{
      'email': email,
      'password': password,
      'fullName': fullName,
      'phone': phone,
    });
  }
}
