import 'dart:convert';

import '../../../core/services/api_client.dart';
import '../models/reminder.dart';

class ReminderService {
  ReminderService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<Reminder> createReminder({
    required String userId,
    required String title,
    required DateTime scheduleAt,
    String? childId,
    String? robotId,
    String? message,
  }) async {
    try {
      final response = await _client.postJson(
        '/reminders',
        <String, dynamic>{
          'userId': userId,
          'childId': _nullableOrNull(childId),
          'robotId': _nullableOrNull(robotId),
          'title': title.trim(),
          'message': _nullableOrNull(message),
          // Backend parses java.time.LocalDateTime, so send Bangkok local time
          // without timezone suffix (no "Z", no "+07:00").
          'scheduleAt': _toBangkokIso8601(scheduleAt),
        },
        withAuth: true,
      );

      final data = response['data'];
      if (data is Map<String, dynamic>) {
        return Reminder.fromJson(data);
      }
      throw const ReminderRequestException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Response data is invalid',
        fieldErrors: <String, String>{},
      );
    } on ApiException catch (error) {
      throw ReminderRequestException.fromApiException(error);
    }
  }

  Future<ReminderPage> listReminders({
    required String userId,
    String? robotId,
    ReminderStatus? status,
    int page = 0,
    int size = 20,
  }) async {
    try {
      final query = <String, String>{
        'userId': userId.trim(),
        if (robotId != null && robotId.trim().isNotEmpty) 'robotId': robotId.trim(),
        if (status != null && status != ReminderStatus.unknown) 'status': status.toApi(),
        'page': page.toString(),
        'size': size.clamp(1, 100).toString(),
      };

      final queryString = Uri(queryParameters: query).query;
      final path = queryString.isEmpty ? '/reminders' : '/reminders?$queryString';
      final response = await _client.getJson(path, withAuth: true);

      final data = response['data'];
      if (data is Map<String, dynamic>) {
        return ReminderPage.fromJson(data);
      }

      return const ReminderPage(
        items: <Reminder>[],
        page: 0,
        size: 20,
        totalElements: 0,
        totalPages: 0,
        hasNext: false,
      );
    } on ApiException catch (error) {
      throw ReminderRequestException.fromApiException(error);
    }
  }

  Future<Reminder> getReminder(String reminderId) async {
    try {
      final response = await _client.getJson('/reminders/$reminderId', withAuth: true);
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        return Reminder.fromJson(data);
      }
      throw const ReminderRequestException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Response data is invalid',
        fieldErrors: <String, String>{},
      );
    } on ApiException catch (error) {
      throw ReminderRequestException.fromApiException(error);
    }
  }

  Future<ReminderExecuteData> getExecuteData(String reminderId) async {
    try {
      final response = await _client.getJson('/reminders/$reminderId/execute-data', withAuth: true);
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        return ReminderExecuteData.fromJson(data);
      }
      throw const ReminderRequestException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Response data is invalid',
        fieldErrors: <String, String>{},
      );
    } on ApiException catch (error) {
      throw ReminderRequestException.fromApiException(error);
    }
  }

  Future<Reminder> cancelReminder(String reminderId) async {
    try {
      final response = await _client.patchJson('/reminders/$reminderId/cancel', <String, dynamic>{}, withAuth: true);
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        return Reminder.fromJson(data);
      }
      throw const ReminderRequestException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Response data is invalid',
        fieldErrors: <String, String>{},
      );
    } on ApiException catch (error) {
      throw ReminderRequestException.fromApiException(error);
    }
  }

  String? _nullableOrNull(String? value) {
    if (value == null) {
      return null;
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  String _toBangkokIso8601(DateTime value) {
    final bangkok = (value.isUtc ? value : value.toUtc()).add(
      const Duration(hours: 7),
    );
    final y = bangkok.year.toString().padLeft(4, '0');
    final m = bangkok.month.toString().padLeft(2, '0');
    final d = bangkok.day.toString().padLeft(2, '0');
    final hh = bangkok.hour.toString().padLeft(2, '0');
    final mm = bangkok.minute.toString().padLeft(2, '0');
    final ss = bangkok.second.toString().padLeft(2, '0');
    final sss = bangkok.millisecond.toString().padLeft(3, '0');
    return '$y-$m-${d}T$hh:$mm:$ss.$sss';
  }
}

class ReminderRequestException implements Exception {
  const ReminderRequestException({
    required this.statusCode,
    required this.code,
    required this.message,
    required this.fieldErrors,
    this.path,
    this.error,
    this.timestamp,
  });

  final int statusCode;
  final String code;
  final String message;
  final Map<String, String> fieldErrors;
  final String? path;
  final String? error;
  final String? timestamp;

  factory ReminderRequestException.fromApiException(ApiException exception) {
    final rawBody = exception.body;
    if (rawBody == null || rawBody.isEmpty) {
      return ReminderRequestException(
        statusCode: exception.statusCode,
        code: 'API_ERROR',
        message: exception.userFacingMessage,
        fieldErrors: const <String, String>{},
      );
    }

    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is! Map<String, dynamic>) {
        return ReminderRequestException(
          statusCode: exception.statusCode,
          code: 'API_ERROR',
          message: exception.userFacingMessage,
          fieldErrors: const <String, String>{},
        );
      }

      final rawFieldErrors = decoded['fieldErrors'];
      final fieldErrors = <String, String>{};
      if (rawFieldErrors is Map) {
        rawFieldErrors.forEach((key, value) {
          fieldErrors[key.toString()] = value?.toString() ?? '';
        });
      }

      return ReminderRequestException(
        statusCode: (decoded['status'] as num?)?.toInt() ?? exception.statusCode,
        code: (decoded['code'] as String?) ?? 'API_ERROR',
        message:
            (decoded['userMessage'] as String?) ??
            (decoded['message'] as String?) ??
            exception.userFacingMessage,
        fieldErrors: fieldErrors,
        path: decoded['path'] as String?,
        error: decoded['error'] as String?,
        timestamp: decoded['timestamp'] as String?,
      );
    } catch (_) {
      return ReminderRequestException(
        statusCode: exception.statusCode,
        code: 'API_ERROR',
        message: exception.userFacingMessage,
        fieldErrors: const <String, String>{},
      );
    }
  }

  @override
  String toString() {
    return 'ReminderRequestException($statusCode, $code): $message';
  }
}
