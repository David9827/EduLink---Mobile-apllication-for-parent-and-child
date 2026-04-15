class Story {
  const Story({
    required this.id,
    required this.title,
    required this.imgUrl,
    required this.minAge,
    required this.maxAge,
    required this.status,
    required this.createdAt,
    this.topicId,
  });

  final String id;
  final String title;
  final String imgUrl;
  final int minAge;
  final int maxAge;
  final String status;
  final DateTime? createdAt;
  final String? topicId;


  factory Story.fromJson(Map<String, dynamic> json) {
    DateTime? parsedCreatedAt;
    final rawCreatedAt = json['createdAt'] as String?;
    if (rawCreatedAt != null && rawCreatedAt.isNotEmpty) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt);
    }

    return Story(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      imgUrl: json['imgUrl'] as String? ?? '',
      minAge: json['minAge'] as int? ?? 0,
      maxAge: json['maxAge'] as int? ?? 0,
      status: json['status'] as String? ?? 'unknown',
      createdAt: parsedCreatedAt,
      topicId: json['topicId'] as String?,
    );
  }
}

class DraftStory {
  const DraftStory({
    required this.id,
    required this.title,
    required this.content,
    required this.imgUrl,
    required this.minAge,
    required this.maxAge,
    required this.status,
    this.topicId,
    this.maxSegmentChars,
  });

  final String id;
  final String title;
  final String content;
  final String imgUrl;
  final int minAge;
  final int maxAge;
  final String status;
  final String? topicId;
  final int? maxSegmentChars;

  factory DraftStory.fromJson(Map<String, dynamic> json) {
    final segments = json['segments'];
    String content = '';
    if (segments is List) {
      final parts = segments
          .whereType<Map<String, dynamic>>()
          .map((segment) => segment['content'] as String? ?? '')
          .where((text) => text.trim().isNotEmpty)
          .toList();
      content = parts.join('\n\n');
    }

    final rawMaxSegmentChars = json['maxSegmentChars'];
    int? maxSegmentChars;
    if (rawMaxSegmentChars is num) {
      maxSegmentChars = rawMaxSegmentChars.toInt();
    } else if (rawMaxSegmentChars is String) {
      maxSegmentChars = int.tryParse(rawMaxSegmentChars);
    }

    return DraftStory(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      content: content,
      imgUrl: json['imgUrl'] as String? ?? '',
      minAge: json['minAge'] as int? ?? 0,
      maxAge: json['maxAge'] as int? ?? 0,
      status: json['status'] as String? ?? 'DRAFT',
      topicId: json['topicId'] as String?,
      maxSegmentChars: maxSegmentChars,
    );
  }
}
