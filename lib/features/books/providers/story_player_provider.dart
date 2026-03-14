import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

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

  static const String robotId = '4f864132-2c3f-4fff-9811-19a840e93473';

  final BooksService _service;
  final AudioPlayer _player = AudioPlayer();

  Story? _story;
  bool _isPlaying = false;
  bool _isBusy = false;
  bool _autoNextEnabled = true;
  String? _error;

  Story? get story => _story;
  bool get isPlaying => _isPlaying;
  bool get isBusy => _isBusy;
  bool get autoNextEnabled => _autoNextEnabled;
  String? get error => _error;

  Future<void> playStory(Story story) async {
    _story = story;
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
      await _player.play(BytesSource(bytes));
      _isPlaying = true;
    } catch (error) {
      _error = 'Playback start failed: $error';
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  Future<void> next() async {
    _setBusy(true);
    _error = null;
    try {
      final bytes = await _service.nextPlayback(robotId: robotId);
      if (bytes.isEmpty) {
        throw Exception('Empty audio payload');
      }
      await _player.play(BytesSource(bytes));
      _isPlaying = true;
    } catch (error) {
      _error = 'Playback next failed: $error';
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  Future<void> stop() async {
    _setBusy(true);
    _error = null;
    try {
      await _service.stopPlayback(robotId: robotId);
      await _player.stop();
      _isPlaying = false;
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

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
