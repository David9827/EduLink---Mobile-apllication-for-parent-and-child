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
