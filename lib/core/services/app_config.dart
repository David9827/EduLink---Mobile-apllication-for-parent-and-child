import '../constants/app_constants.dart';
import 'storage_service.dart';

class AppConfig {
  static const String _apiBaseUrlKey = 'api_base_url';
  static const String _wsRobotUrlKey = 'ws_robot_url';

  static String apiBaseUrl = AppConstants.apiBaseUrl;
  static String wsRobotUrl = AppConstants.wsRobotUrl;

  static Future<void> load() async {
    final storage = StorageService();
    apiBaseUrl = (await storage.readString(_apiBaseUrlKey)) ?? AppConstants.apiBaseUrl;
    wsRobotUrl = (await storage.readString(_wsRobotUrlKey)) ?? AppConstants.wsRobotUrl;
  }

  static Future<void> save({
    required String apiBaseUrl,
    required String wsRobotUrl,
  }) async {
    final storage = StorageService();
    AppConfig.apiBaseUrl = apiBaseUrl;
    AppConfig.wsRobotUrl = wsRobotUrl;
    await storage.writeString(_apiBaseUrlKey, apiBaseUrl);
    await storage.writeString(_wsRobotUrlKey, wsRobotUrl);
  }

  static Future<void> reset() async {
    final storage = StorageService();
    await storage.removeString(_apiBaseUrlKey);
    await storage.removeString(_wsRobotUrlKey);
    apiBaseUrl = AppConstants.apiBaseUrl;
    wsRobotUrl = AppConstants.wsRobotUrl;
  }
}
