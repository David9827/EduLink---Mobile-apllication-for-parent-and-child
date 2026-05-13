class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sessionId,
    required this.content,
    required this.role,
    required this.emotion,
    required this.createdAt,
  });

  final String id;
  final String sessionId;
  final String content;
  final String role;
  final String? emotion;
  final DateTime createdAt;

  bool get isUser => role.toUpperCase() == 'USER';

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String? ?? '',
      sessionId: json['sessionId'] as String? ?? '',
      content: json['content'] as String? ?? '',
      role: json['role'] as String? ?? '',
      emotion: json['emotion'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
