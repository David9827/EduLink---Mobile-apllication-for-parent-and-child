import '../../../core/services/api_client.dart';
import 'dart:typed_data';

import '../models/books.dart';

class BooksService {
  BooksService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<Story>> fetchStories() async {
    final response = await _client.getJson('/stories?status=PUBLISHED');
    final raw = _extractItems(response);
    return _mapStories(raw);
  }

  Future<List<Story>> fetchStoriesByStatus(String status) async {
    final response = await _client.getJson('/stories?status=$status');
    final raw = _extractItems(response);
    return _mapStories(raw);
  }

  Future<DraftStory> fetchDraftById(String storyId) async {
    final response = await _client.getJson('/stories/drafts/$storyId');
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return DraftStory.fromJson(data);
    }
    return DraftStory.fromJson(<String, dynamic>{});
  }

  Future<List<Story>> searchStories(String query) async {
    final encoded = Uri.encodeQueryComponent(query);
    final response = await _client.getJson('/stories/search?query=$encoded&status=PUBLISHED');
    final raw = _extractItems(response);
    return _mapStories(raw);
  }

  Future<Uint8List> startPlayback({
    required String robotId,
    required String storyId,
  }) async {
    return _client.postBytes(
      '/stories/playback/start',
      {
        'robotId': robotId,
        'storyId': storyId,
      },
    );
  }

  Future<void> stopPlayback({
    required String robotId,
  }) async {
    await _client.postJson(
      '/stories/playback/stop',
      {
        'robotId': robotId,
      },
    );
  }

  Future<Uint8List> nextPlayback({
    required String robotId,
  }) async {
    return _client.postBytes(
      '/stories/playback/next',
      {
        'robotId': robotId,
      },
    );
  }

  Future<void> sendRobotStoryCommand({
    required String robotId,
    required String action,
    required String type,
    required String storyId,
    bool commandPresent = true,
  }) async {
    await _client.postJson(
      '/robots/$robotId/commands',
      {
        'action': action,
        'type': type,
        'storyId': storyId,
        'commandPresent': commandPresent,
      },
    );
  }

  Future<void> createStory({
    required String title,
    required String content,
    required String? topicId,
    required int minAge,
    required int maxAge,
    required String? imgUrl,
    required String status,
    required int maxSegmentChars,
  }) async {
    await _client.postJson(
      '/stories',
      {
        'title': title,
        'content': content,
        'topicId': topicId,
        'minAge': minAge,
        'maxAge': maxAge,
        'imgUrl': imgUrl,
        'status': status,
        'maxSegmentChars': maxSegmentChars,
      },
    );
  }

  Future<void> updateDraft({
    required String storyId,
    required String title,
    required String content,
    required String? topicId,
    required int minAge,
    required int maxAge,
    required String? imgUrl,
    required String status,
    required int maxSegmentChars,
  }) async {
    await _client.patchJson(
      '/stories/drafts/$storyId',
      {
        'title': title,
        'content': content,
        'topicId': topicId,
        'minAge': minAge,
        'maxAge': maxAge,
        'imgUrl': imgUrl,
        'status': status,
        'maxSegmentChars': maxSegmentChars,
      },
    );
  }

  dynamic _extractItems(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      final items = data['items'];
      if (items is List) {
        return items;
      }
    }
    return response['items'] ?? response['stories'] ?? response['data'] ?? response;
  }

  List<Story> _mapStories(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(Story.fromJson)
          .toList();
    }
    return const [];
  }
}
