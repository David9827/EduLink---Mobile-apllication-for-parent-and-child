import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

import '../models/books.dart';
import '../services/books_service.dart';

class StoryDetailPage extends StatefulWidget {
  const StoryDetailPage({super.key, required this.story});

  final Story story;

  @override
  State<StoryDetailPage> createState() => _StoryDetailPageState();
}

class _StoryDetailPageState extends State<StoryDetailPage> {
  static const String _robotId = '4f864132-2c3f-4fff-9811-19a840e93473';

  final BooksService _service = BooksService();
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  bool _isBusy = false;
  bool _isRobotReading = false;
  String? _error;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _startPlayback() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      final bytes = await _service.startPlayback(
        robotId: _robotId,
        storyId: widget.story.id,
      );
      if (bytes.isEmpty) {
        throw Exception('Empty audio payload');
      }
      await _player.play(BytesSource(bytes));
      setState(() => _isPlaying = true);
    } catch (error) {
      setState(() => _error = 'Playback start failed: $error');
    } finally {
      setState(() => _isBusy = false);
    }
  }

  Future<void> _stopPlayback() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await _service.stopPlayback(robotId: _robotId);
      await _player.stop();
      setState(() => _isPlaying = false);
    } catch (error) {
      setState(() => _error = 'Playback stop failed: $error');
    } finally {
      setState(() => _isBusy = false);
    }
  }

  Future<void> _nextPlayback() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      final bytes = await _service.nextPlayback(robotId: _robotId);
      if (bytes.isEmpty) {
        throw Exception('Empty audio payload');
      }
      await _player.play(BytesSource(bytes));
      setState(() => _isPlaying = true);
    } catch (error) {
      setState(() => _error = 'Playback next failed: $error');
    } finally {
      setState(() => _isBusy = false);
    }
  }

  Future<void> _startRobotStory() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await _service.sendRobotStoryCommand(
        robotId: _robotId,
        action: 'START',
        type: 'START_STORY',
        storyId: widget.story.id,
        commandPresent: true,
      );
      setState(() => _isRobotReading = true);
    } catch (error) {
      setState(() => _error = 'Robot start failed: $error');
    } finally {
      setState(() => _isBusy = false);
    }
  }

  Future<void> _stopRobotStory() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await _service.sendRobotStoryCommand(
        robotId: _robotId,
        action: 'STOP',
        type: 'STOP_STORY',
        storyId: widget.story.id,
        commandPresent: true,
      );
      setState(() => _isRobotReading = false);
    } catch (error) {
      setState(() => _error = 'Robot stop failed: $error');
    } finally {
      setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFF1B2B5A),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                height: 280,
                width: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.network(
                    story.imgUrl,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              story.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B2B5A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Độ tuổi: ${story.minAge}-${story.maxAge}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Điều khiển phát truyện',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1B2B5A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isBusy
                              ? null
                              : (_isPlaying ? _stopPlayback : _startPlayback),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isPlaying ? Colors.redAccent : const Color(0xFF3354F4),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(_isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded),
                          label: Text(_isPlaying ? 'Stop' : 'Play'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isBusy ? null : _nextPlayback,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF3354F4),
                            side: const BorderSide(color: Color(0xFF3354F4)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.skip_next_rounded),
                          label: const Text('Next'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isBusy
                              ? null
                              : (_isRobotReading ? _stopRobotStory : _startRobotStory),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isRobotReading ? Colors.orange : const Color(0xFF5B7FFF),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(_isRobotReading ? Icons.stop_circle_outlined : Icons.smart_toy_outlined),
                          label: Text(_isRobotReading ? 'Stop Robot' : 'Robot đọc'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Robot: $_robotId',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
