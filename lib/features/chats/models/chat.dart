class Chat {
  const Chat({
    required this.id,
    required this.robotId,
    required this.title,
    required this.lastMessage,
  });

  final String id;
  final String robotId;
  final String title;
  final String lastMessage;

  factory Chat.fromJson(Map<String, dynamic> json) {
    return Chat(
      id: json['id'] as String? ?? '',
      robotId: json['botId'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled',
      lastMessage: json['lastMessage'] as String? ?? '',
    );
  }
}
