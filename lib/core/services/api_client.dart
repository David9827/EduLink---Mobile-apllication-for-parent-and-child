import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';
import 'app_config.dart';
import 'storage_service.dart';

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl, StorageService? storage})
      : _client = client ?? http.Client(),
        _baseUrlOverride = baseUrl,
        _storage = storage ?? StorageService();

  final http.Client _client;
  final String? _baseUrlOverride;
  final StorageService _storage;

  Future<Map<String, dynamic>> getJson(String path, {bool withAuth = false}) async {
    final uri = _buildUri(path);
    final response = await _client.get(uri, headers: await _buildHeaders(withAuth: withAuth));
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    bool withAuth = false,
  }) async {
    final uri = _buildUri(path);
    final response = await _client.post(
      uri,
      headers: await _buildHeaders(withAuth: withAuth),
      body: jsonEncode(body),
    );
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body, {
    bool withAuth = false,
  }) async {
    final uri = _buildUri(path);
    final response = await _client.patch(
      uri,
      headers: await _buildHeaders(withAuth: withAuth),
      body: jsonEncode(body),
    );
    return _decodeResponse(response);
  }

  Future<Uint8List> postBytes(
    String path,
    Map<String, dynamic> body, {
    bool withAuth = false,
  }) async {
    final uri = _buildUri(path);
    final headers = await _buildHeaders(withAuth: withAuth);
    headers['Accept'] = '*/*';
    final response = await _client.post(
      uri,
      headers: headers,
      body: jsonEncode(body),
    );
    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      return response.bodyBytes;
    }
    throw ApiException(
      statusCode: status,
      message: 'Request failed',
      body: response.body,
    );
  }

  Uri _buildUri(String path) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final baseUrl = _baseUrlOverride ?? AppConfig.apiBaseUrl;
    return Uri.parse('$baseUrl$normalized');
  }

  Map<String, String> _baseHeaders() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  Future<Map<String, String>> _buildHeaders({required bool withAuth}) async {
    final headers = _baseHeaders();
    if (!withAuth) {
      return headers;
    }
    final token = await _storage.readString(AppConstants.accessTokenKey);
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      if (response.body.isEmpty) {
        return <String, dynamic>{};
      }
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return <String, dynamic>{'data': decoded};
    }

    throw ApiException(
      statusCode: status,
      message: 'Request failed',
      body: response.body,
    );
  }

  void dispose() {
    _client.close();
  }
}

class ApiException implements Exception {
  ApiException({required this.statusCode, required this.message, this.body});

  final int statusCode;
  final String message;
  final String? body;
  late final _ApiErrorBody? _parsedBody = _tryParseBody();

  String get userFacingMessage {
    final rawUserMessage = _parsedBody?.userMessage;
    if (rawUserMessage != null && rawUserMessage.isNotEmpty) {
      return rawUserMessage;
    }

    final rawMessage = _parsedBody?.message;
    if (rawMessage != null && rawMessage.isNotEmpty) {
      return rawMessage;
    }

    if (message.trim().isNotEmpty) {
      return message;
    }
    return 'Something went wrong. Please try again.';
  }

  String? get code => _parsedBody?.code;
  String? get requestId => _parsedBody?.requestId;
  Map<String, String> get fieldErrors => _parsedBody?.fieldErrors ?? const {};

  @override
  String toString() {
    final parsed = _parsedBody;
    if (parsed != null && parsed.userMessage != null && parsed.userMessage!.isNotEmpty) {
      return 'ApiException($statusCode): ${parsed.userMessage}';
    }
    if (body == null || body!.isEmpty) {
      return 'ApiException($statusCode): $userFacingMessage';
    }
    return 'ApiException($statusCode): $message - $body';
  }

  _ApiErrorBody? _tryParseBody() {
    final raw = body;
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final rawFieldErrors = decoded['fieldErrors'];
      final fieldErrors = <String, String>{};
      if (rawFieldErrors is Map) {
        rawFieldErrors.forEach((key, value) {
          fieldErrors[key.toString()] = value?.toString() ?? '';
        });
      }

      return _ApiErrorBody(
        message: _readString(decoded['message']),
        userMessage: _readString(decoded['userMessage']),
        code: _readString(decoded['code']),
        requestId: _readString(decoded['requestId']),
        fieldErrors: fieldErrors,
      );
    } catch (_) {
      return null;
    }
  }

  String? _readString(dynamic value) {
    if (value == null) {
      return null;
    }
    final text = value.toString().trim();
    if (text.isEmpty) {
      return null;
    }
    return text;
  }
}

class _ApiErrorBody {
  const _ApiErrorBody({
    this.message,
    this.userMessage,
    this.code,
    this.requestId,
    required this.fieldErrors,
  });

  final String? message;
  final String? userMessage;
  final String? code;
  final String? requestId;
  final Map<String, String> fieldErrors;
}
