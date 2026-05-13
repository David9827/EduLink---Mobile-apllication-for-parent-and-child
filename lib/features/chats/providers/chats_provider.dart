import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/services/api_client.dart';
import '../models/chat.dart';
import '../models/chat_message.dart';
import '../services/chats_service.dart';

class ChatsProvider extends ChangeNotifier {
  ChatsProvider({ChatsService? service}) : _service = service ?? ChatsService();

  final ChatsService _service;
  static const int _defaultMessagePageSize = 20;

  List<Chat> _chats = const [];
  List<ChatMessage> _messages = const [];
  bool _isLoading = false;
  bool _isLoadingMoreMessages = false;
  bool _hasMoreMessages = true;
  String? _nextCursor;
  String? _activeRobotId;
  String? _activeSessionId;
  String? _error;
  StreamSubscription<dynamic>? _subscription;

  List<Chat> get chats => _chats;
  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isLoadingMoreMessages => _isLoadingMoreMessages;
  bool get hasMoreMessages => _hasMoreMessages;
  String? get activeSessionId => _activeSessionId;
  String? get error => _error;

  Future<void> loadChats() async {
    _setLoading(true);
    _error = null;

    try {
      _chats = await _service.fetchRecentChats();
    } on ApiException catch (error) {
      if (_isInvalidCursor(error)) {
        _hasMoreMessages = false;
        _nextCursor = null;
        _error = 'ApiException(400): INVALID_CURSOR';
      } else {
        _error = error.userFacingMessage;
      }
    } catch (error) {
      _error = 'Unexpected error: $error';
    }

    _setLoading(false);
  }

  Future<void> loadMessages({
    required String robotId,
    int size = _defaultMessagePageSize,
    bool reset = true,
  }) async {
    if (_activeRobotId != robotId) {
      reset = true;
    }

    if (reset) {
      _activeRobotId = robotId;
      _activeSessionId = null;
      _nextCursor = null;
      _hasMoreMessages = true;
      _messages = const [];
    }

    _setLoading(true);
    _error = null;

    try {
      final fetchedPage = await _service.fetchMessages(
        robotId: robotId,
        cursor: null,
        limit: size,
      );
      _messages = _normalizeMessages(fetchedPage.items);
      _activeSessionId = _pickSessionId(_messages) ?? _activeSessionId;
      _nextCursor = _normalizeCursor(fetchedPage.nextCursor);
      _hasMoreMessages = fetchedPage.hasMore && _nextCursor != null;
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Unexpected error: $error';
    }

    _setLoading(false);
  }

  Future<void> refreshLatestMessages({
    required String robotId,
    int size = _defaultMessagePageSize,
  }) async {
    if (_activeRobotId != robotId || _messages.isEmpty) {
      await loadMessages(robotId: robotId, size: size, reset: true);
      return;
    }

    try {
      final fetchedPage = await _service.fetchMessages(
        robotId: robotId,
        cursor: null,
        limit: size,
      );
      final previousMessages = _messages;
      final mergedMessages = _normalizeMessages(<ChatMessage>[
        ..._messages,
        ...fetchedPage.items,
      ]);
      final previousSessionId = _activeSessionId;
      _activeSessionId = _pickSessionId(mergedMessages) ?? _activeSessionId;
      _messages = mergedMessages;

      final shouldUpdatePaging = _nextCursor == null;
      if (shouldUpdatePaging) {
        final newCursor = _normalizeCursor(fetchedPage.nextCursor);
        _nextCursor = newCursor;
        _hasMoreMessages = fetchedPage.hasMore && newCursor != null;
      }

      final messagesChanged = !_isSameMessageList(previousMessages, mergedMessages);
      final sessionChanged = previousSessionId != _activeSessionId;
      if (messagesChanged || sessionChanged) {
        notifyListeners();
      }
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
      notifyListeners();
    } catch (error) {
      _error = 'Unexpected error: $error';
      notifyListeners();
    }
  }

  Future<void> loadMoreMessages({
    required String robotId,
    int size = _defaultMessagePageSize,
  }) async {
    if (_isLoadingMoreMessages || _isLoading || !_hasMoreMessages) return;

    if (_activeRobotId != robotId) {
      await loadMessages(robotId: robotId, size: size, reset: true);
      return;
    }

    _isLoadingMoreMessages = true;
    _error = null;
    notifyListeners();

    try {
      final requestedCursor = _nextCursor;
      final beforeCount = _messages.length;
      final fetchedPage = await _service.fetchMessages(
        robotId: robotId,
        cursor: requestedCursor,
        limit: size,
      );
      final fetched = fetchedPage.items;

      _messages = _normalizeMessages(<ChatMessage>[..._messages, ...fetched]);
      _activeSessionId = _pickSessionId(_messages) ?? _activeSessionId;
      final addedCount = _messages.length - beforeCount;
      final newCursor = _normalizeCursor(fetchedPage.nextCursor);
      final hasMoreByServer = fetchedPage.hasMore && newCursor != null;

      if (addedCount == 0 && (newCursor == null || newCursor == requestedCursor)) {
        _hasMoreMessages = false;
      } else {
        _hasMoreMessages = hasMoreByServer;
      }
      _nextCursor = newCursor;
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Unexpected error: $error';
    }

    _isLoadingMoreMessages = false;
    notifyListeners();
  }

  Future<bool> sendChatMessage({
    required String message,
    String emotion = 'NEUTRAL',
    String? sessionId,
  }) async {
    final resolvedMessage = message.trim();
    if (resolvedMessage.isEmpty) {
      return false;
    }

    final resolvedSessionId = _normalizeSessionId(sessionId) ??
        _normalizeSessionId(_activeSessionId) ??
        _pickSessionId(_messages);
    if (resolvedSessionId == null) {
      _error = 'Missing sessionId. Please reload chat and try again.';
      notifyListeners();
      return false;
    }

    _error = null;
    notifyListeners();
    try {
      final result = await _service.sendSessionChat(
        sessionId: resolvedSessionId,
        message: resolvedMessage,
        emotion: emotion,
      );
      _activeSessionId = _normalizeSessionId(result.sessionId) ?? resolvedSessionId;
      _messages = _normalizeMessages(<ChatMessage>[
        ..._messages,
        result.userMessage,
        result.assistantMessage,
      ]);
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
      notifyListeners();
      return false;
    } catch (error) {
      _error = 'Unexpected error: $error';
      notifyListeners();
      return false;
    }
  }

  void startSocket() {
    _service.connectSocket();
    _subscription?.cancel();
    _subscription = _service.messages.listen(_handleSocketEvent);
  }

  Future<void> stopSocket() async {
    await _subscription?.cancel();
    await _service.disconnectSocket();
  }

  void _handleSocketEvent(dynamic event) {
    final chat = _parseChatEvent(event);
    if (chat == null) {
      return;
    }

    _chats = [chat, ..._chats.where((item) => item.id != chat.id)];
    notifyListeners();
  }

  Chat? _parseChatEvent(dynamic event) {
    if (event is Map<String, dynamic>) {
      return Chat.fromJson(event);
    }
    if (event is String) {
      try {
        final decoded = jsonDecode(event);
        if (decoded is Map<String, dynamic>) {
          return Chat.fromJson(decoded);
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  List<ChatMessage> _normalizeMessages(List<ChatMessage> input) {
    final dedup = <String, ChatMessage>{};
    for (final message in input) {
      final key = message.id.trim().isNotEmpty
          ? message.id
          : '${message.role}|${message.createdAt.toIso8601String()}|${message.content}';
      dedup[key] = message;
    }

    final normalized = dedup.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return normalized;
  }

  String? _normalizeCursor(String? cursor) {
    if (cursor == null) {
      return null;
    }
    final trimmed = cursor.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String? _normalizeSessionId(String? sessionId) {
    if (sessionId == null) {
      return null;
    }
    final trimmed = sessionId.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String? _pickSessionId(List<ChatMessage> messages) {
    for (final message in messages) {
      final sessionId = _normalizeSessionId(message.sessionId);
      if (sessionId != null) {
        return sessionId;
      }
    }
    return null;
  }

  bool _isSameMessageList(List<ChatMessage> before, List<ChatMessage> after) {
    if (identical(before, after)) {
      return true;
    }
    if (before.length != after.length) {
      return false;
    }
    for (var i = 0; i < before.length; i++) {
      final left = before[i];
      final right = after[i];
      if (left.id != right.id ||
          left.sessionId != right.sessionId ||
          left.content != right.content ||
          left.role != right.role ||
          left.emotion != right.emotion ||
          left.createdAt != right.createdAt) {
        return false;
      }
    }
    return true;
  }

  bool _isInvalidCursor(ApiException error) {
    if (error.statusCode != 400) {
      return false;
    }
    final body = error.body;
    if (body == null || body.isEmpty) {
      return false;
    }
    return body.contains('INVALID_CURSOR');
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _service.disconnectSocket();
    super.dispose();
  }
}
