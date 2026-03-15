import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/books.dart';
import '../services/books_service.dart';
import '../providers/story_player_provider.dart';
import '../../home/providers/robots_provider.dart';
import '../../home/models/robot.dart';

class StoryDetailPage extends StatefulWidget {
  const StoryDetailPage({super.key, required this.story});

  final Story story;

  @override
  State<StoryDetailPage> createState() => _StoryDetailPageState();
}

class _StoryDetailPageState extends State<StoryDetailPage> {
  final BooksService _service = BooksService();
  bool _isRobotBusy = false;
  bool _isRobotReading = false;
  String? _error;

  String? _resolveRobotId() {
    final robotId = context.read<RobotsProvider>().selectedRobotId;
    if (robotId == null || robotId.isEmpty) {
      return null;
    }
    return robotId;
  }

  void _setError(String message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  Future<String?> _pickRobotIdIfNeeded() async {
    final robotsProvider = context.read<RobotsProvider>();
    if (robotsProvider.robots.isEmpty) {
      await robotsProvider.loadRobots();
    }
    if (robotsProvider.robots.isEmpty) {
      return null;
    }
    final selected = robotsProvider.selectedRobotId;
    final robotId = await _showRobotPicker(
      robotsProvider.robots,
      selectedId: selected,
    );
    if (robotId != null) {
      final picked = robotsProvider.robots.firstWhere((r) => r.id == robotId);
      robotsProvider.selectRobot(picked);
    }
    return robotsProvider.selectedRobotId;
  }

  Future<String?> _showRobotPicker(List<Robot> robots, {String? selectedId}) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Select a robot',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: robots.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final robot = robots[index];
                    final isSelected = robot.id == selectedId;
                    return ListTile(
                      onTap: () => Navigator.of(context).pop(robot.id),
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFF1F4FF),
                        backgroundImage: robot.avatarUrl.isNotEmpty
                            ? NetworkImage(robot.avatarUrl)
                            : const NetworkImage('https://i.pravatar.cc/150?img=53'),
                      ),
                      title: Text(
                        robot.name.isNotEmpty ? robot.name : 'Robot',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(robot.location ?? 'Unknown area'),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle, color: Color(0xFF3354F4))
                          : const Icon(Icons.chevron_right),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _startPlayback() async {
    final robotId = _resolveRobotId();
    if (robotId == null) {
      _setError('Please select a robot first.');
      return;
    }
    await context.read<StoryPlayerProvider>().playStory(widget.story, robotId: robotId);
  }

  Future<void> _stopPlayback() async {
    final robotId = _resolveRobotId();
    if (robotId == null) {
      _setError('Please select a robot first.');
      return;
    }
    await context.read<StoryPlayerProvider>().stop(robotId: robotId);
  }

  Future<void> _nextPlayback() async {
    final robotId = _resolveRobotId();
    if (robotId == null) {
      _setError('Please select a robot first.');
      return;
    }
    await context.read<StoryPlayerProvider>().next(robotId: robotId);
  }

  Future<void> _startRobotStory() async {
    final robotId = await _pickRobotIdIfNeeded();
    if (robotId == null) {
      _setError('Please select a robot first.');
      return;
    }
    setState(() {
      _isRobotBusy = true;
      _error = null;
    });
    try {
      await _service.sendRobotStoryCommand(
        robotId: robotId,
        action: 'START',
        type: 'START_STORY',
        storyId: widget.story.id,
        commandPresent: true,
      );
      setState(() => _isRobotReading = true);
    } catch (error) {
      setState(() => _error = 'Robot start failed: $error');
    } finally {
      setState(() => _isRobotBusy = false);
    }
  }

  Future<void> _stopRobotStory() async {
    final robotId = _resolveRobotId();
    if (robotId == null) {
      _setError('Please select a robot first.');
      return;
    }
    setState(() {
      _isRobotBusy = true;
      _error = null;
    });
    try {
      await _service.sendRobotStoryCommand(
        robotId: robotId,
        action: 'STOP',
        type: 'STOP_STORY',
        storyId: widget.story.id,
        commandPresent: true,
      );
      setState(() => _isRobotReading = false);
    } catch (error) {
      setState(() => _error = 'Robot stop failed: $error');
    } finally {
      setState(() => _isRobotBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final player = context.watch<StoryPlayerProvider>();
    final robotId = context.watch<RobotsProvider>().selectedRobotId;
    final isCurrentStory = player.story?.id == story.id;
    final isPlaying = isCurrentStory && player.isPlaying;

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
                  if (_error != null || player.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _error ?? player.error!,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: player.isBusy || robotId == null
                              ? null
                              : (isPlaying ? _stopPlayback : _startPlayback),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isPlaying ? Colors.redAccent : const Color(0xFF3354F4),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded),
                          label: Text(isPlaying ? 'Stop' : 'Play'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: player.isBusy || robotId == null ? null : _nextPlayback,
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
                          onPressed: _isRobotBusy
                              ? null
                              : (_isRobotReading ? _stopRobotStory : _startRobotStory),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isRobotReading ? Colors.orange : const Color(0xFF4FB987),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Text(
                        'Auto Next',
                        style: TextStyle(fontSize: 12, color: Color(0xFF1B2B5A)),
                      ),
                      const SizedBox(width: 6),
                      Transform.scale(
                        scale: 0.85,
                        child: Switch(
                          value: player.autoNextEnabled,
                          onChanged: player.isBusy
                              ? null
                              : (value) {
                                  player.setAutoNext(value);
                                },
                          activeColor: const Color(0xFF3354F4),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    robotId == null ? 'Robot: not selected' : 'Robot: $robotId',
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
