import '../../../core/services/api_client.dart';
import '../../../core/services/websocket_client.dart';
import '../models/chat.dart';
import '../models/chat_message.dart';

class ChatsService {
  ChatsService({ApiClient? client, WebSocketClient? socket})
      : _client = client ?? ApiClient(),
        _socket = socket ?? WebSocketClient();

  final ApiClient _client;
  final WebSocketClient _socket;

  Stream<dynamic> get messages => _socket.stream;

  void connectSocket() {
    _socket.connect();
  }

  Future<void> disconnectSocket() {
    return _socket.disconnect();
  }

  void sendMessage(Map<String, dynamic> payload) {
    _socket.send(payload);
  }

  Future<List<Chat>> fetchRecentChats() async {
    final response = await _client.getJson('/chats');
    final raw = response['items'] ?? response['chats'] ?? response['data'] ?? response;
    return _mapChats(raw);
  }

  Future<ChatMessagesPage> fetchMessages({
    required String robotId,
    String? cursor,
    int limit = 20,
  }) async {
    final normalizedLimit = limit < 1
        ? 1
        : (limit > 100 ? 100 : limit);
    final encodedRobotId = Uri.encodeQueryComponent(robotId);
    final encodedCursor = cursor == null || cursor.trim().isEmpty
        ? null
        : Uri.encodeQueryComponent(cursor);
    final query = encodedCursor == null
        ? '/conversations/messages?robotId=$encodedRobotId&limit=$normalizedLimit'
        : '/conversations/messages?robotId=$encodedRobotId&cursor=$encodedCursor&limit=$normalizedLimit';

    final response = await _client.getJson(
      query,
      withAuth: true,
    );

    final payload = response['data'] is Map<String, dynamic>
        ? response['data'] as Map<String, dynamic>
        : response;
    final items = _mapMessages(payload['items']);
    final nextCursorRaw = payload['nextCursor'];
    final nextCursor = nextCursorRaw is String && nextCursorRaw.trim().isNotEmpty
        ? nextCursorRaw
        : null;
    final hasMoreRaw = payload['hasMore'];
    final hasMore = hasMoreRaw is bool ? hasMoreRaw : nextCursor != null;

    return ChatMessagesPage(
      items: items,
      nextCursor: nextCursor,
      hasMore: hasMore,
    );
  }

  Future<SessionChatResult> sendSessionChat({
    required String sessionId,
    required String message,
    String? emotion,
  }) async {
    final resolvedSessionId = sessionId.trim();
    if (resolvedSessionId.isEmpty) {
      throw ArgumentError('sessionId is required');
    }
    final resolvedMessage = message.trim();
    if (resolvedMessage.isEmpty) {
      throw ArgumentError('message is required');
    }

    final payload = <String, dynamic>{
      'message': resolvedMessage,
    };
    final resolvedEmotion = emotion?.trim();
    if (resolvedEmotion != null && resolvedEmotion.isNotEmpty) {
      payload['emotion'] = resolvedEmotion;
    }

    final encodedSessionId = Uri.encodeComponent(resolvedSessionId);
    final response = await _client.postJson(
      '/conversations/sessions/$encodedSessionId/chat',
      payload,
      withAuth: true,
    );

    final data = response['data'] is Map<String, dynamic>
        ? response['data'] as Map<String, dynamic>
        : <String, dynamic>{};
    final userJson = data['userMessage'] is Map<String, dynamic>
        ? data['userMessage'] as Map<String, dynamic>
        : <String, dynamic>{};
    final assistantJson = data['assistantMessage'] is Map<String, dynamic>
        ? data['assistantMessage'] as Map<String, dynamic>
        : <String, dynamic>{};

    return SessionChatResult(
      sessionId: (data['sessionId'] as String?)?.trim() ?? resolvedSessionId,
      robotId: (data['robotId'] as String?)?.trim() ?? '',
      userMessage: ChatMessage.fromJson(userJson),
      assistantMessage: ChatMessage.fromJson(assistantJson),
      provider: (data['provider'] as String?)?.trim(),
      model: (data['model'] as String?)?.trim(),
    );
  }

  List<Chat> _mapChats(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(Chat.fromJson)
          .toList();
    }
    return const [];
  }

  List<ChatMessage> _mapMessages(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList();
    }
    return const [];
  }
}

class ChatMessagesPage {
  const ChatMessagesPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<ChatMessage> items;
  final String? nextCursor;
  final bool hasMore;
}

class SessionChatResult {
  const SessionChatResult({
    required this.sessionId,
    required this.robotId,
    required this.userMessage,
    required this.assistantMessage,
    this.provider,
    this.model,
  });

  final String sessionId;
  final String robotId;
  final ChatMessage userMessage;
  final ChatMessage assistantMessage;
  final String? provider;
  final String? model;
}
