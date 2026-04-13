import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/services/api_client.dart';
import '../models/books.dart';
import '../services/books_service.dart';

class StoryPlayerProvider extends ChangeNotifier {
  StoryPlayerProvider({BooksService? service})
      : _service = service ?? BooksService() {
    _player.setReleaseMode(ReleaseMode.stop);
    _player.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.completed) {
        _isPlaying = false;
        notifyListeners();
        if (_autoNextEnabled && !_isBusy) {
          next();
        }
      }
    });
  }

  final BooksService _service;
  final AudioPlayer _player = AudioPlayer();
  String? _tempAudioPath;

  Story? _story;
  String? _robotId;
  bool _isPlaying = false;
  bool _isBusy = false;
  bool _autoNextEnabled = true;
  String? _error;

  Story? get story => _story;
  bool get isPlaying => _isPlaying;
  bool get isBusy => _isBusy;
  bool get autoNextEnabled => _autoNextEnabled;
  String? get error => _error;

  Future<void> playStory(Story story, {required String robotId}) async {
    _story = story;
    _robotId = robotId;
    _setBusy(true);
    _error = null;
    try {
      final bytes = await _service.startPlayback(
        robotId: robotId,
        storyId: story.id,
      );
      if (bytes.isEmpty) {
        throw Exception('Empty audio payload');
      }
      await _playBytes(bytes);
      _isPlaying = true;
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Playback start failed: $error';
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  Future<void> next({String? robotId}) async {
    _setBusy(true);
    _error = null;
    try {
      final resolvedRobotId = robotId ?? _robotId;
      if (resolvedRobotId == null || resolvedRobotId.isEmpty) {
        throw Exception('Robot not selected');
      }
      final bytes = await _service.nextPlayback(robotId: resolvedRobotId);
      if (bytes.isEmpty) {
        throw Exception('Empty audio payload');
      }
      await _playBytes(bytes);
      _isPlaying = true;
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Playback next failed: $error';
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  Future<void> stop({String? robotId}) async {
    _setBusy(true);
    _error = null;
    try {
      final resolvedRobotId = robotId ?? _robotId;
      if (resolvedRobotId == null || resolvedRobotId.isEmpty) {
        throw Exception('Robot not selected');
      }
      await _service.stopPlayback(robotId: resolvedRobotId);
      await _player.stop();
      _isPlaying = false;
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Playback stop failed: $error';
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  void setAutoNext(bool value) {
    _autoNextEnabled = value;
    notifyListeners();
  }

  void clear() {
    _story = null;
    _isPlaying = false;
    _error = null;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  Future<void> _playBytes(Uint8List bytes) async {
    if (Platform.isIOS) {
      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/story_audio_${DateTime.now().millisecondsSinceEpoch}.wav';
      await File(filePath).writeAsBytes(bytes, flush: true);
      if (_tempAudioPath != null && _tempAudioPath != filePath) {
        try {
          await File(_tempAudioPath!).delete();
        } catch (_) {}
      }
      _tempAudioPath = filePath;
      await _player.play(DeviceFileSource(filePath));
      return;
    }

    await _player.play(BytesSource(bytes));
  }

  @override
  void dispose() {
    if (_tempAudioPath != null) {
      try {
        File(_tempAudioPath!).deleteSync();
      } catch (_) {}
    }
    _player.dispose();
    super.dispose();
  }
}
