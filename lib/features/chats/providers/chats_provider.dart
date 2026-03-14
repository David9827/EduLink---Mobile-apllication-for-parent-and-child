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

  List<Chat> _chats = const [];
  List<ChatMessage> _messages = const [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription<dynamic>? _subscription;

  List<Chat> get chats => _chats;
  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadChats() async {
    _setLoading(true);
    _error = null;

    try {
      _chats = await _service.fetchRecentChats();
    } on ApiException catch (error) {
      _error = error.toString();
    } catch (error) {
      _error = 'Unexpected error: $error';
    }

    _setLoading(false);
  }

  Future<void> loadMessages({
    required String robotId,
    int page = 0,
    int size = 20,
  }) async {
    _setLoading(true);
    _error = null;

    try {
      _messages = await _service.fetchMessages(robotId: robotId, page: page, size: size);
    } on ApiException catch (error) {
      _error = error.toString();
    } catch (error) {
      _error = 'Unexpected error: $error';
    }

    _setLoading(false);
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

  @override
  void dispose() {
    _subscription?.cancel();
    _service.disconnectSocket();
    super.dispose();
  }
}
