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

  Future<List<ChatMessage>> fetchMessages({
    required String robotId,
    int page = 0,
    int size = 20,
  }) async {
    final response = await _client.getJson(
      '/conversations/messages?robotId=$robotId&page=$page&size=$size',
      withAuth: true,
    );
    final raw = response['data'] is Map<String, dynamic> ? response['data']['items'] : response['items'];
    return _mapMessages(raw);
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
