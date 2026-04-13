import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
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

  // --- Logic Helpers (Giữ nguyên logic của bạn) ---
  String? _resolveRobotId() => context.read<RobotsProvider>().selectedRobotId;

  void _setError(String message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  // --- UI Build ---
  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final player = context.watch<StoryPlayerProvider>();
    final robotsProvider = context.watch<RobotsProvider>();
    final robotId = robotsProvider.selectedRobotId;
    final selectedRobot = robotsProvider.robots.cast<Robot?>().firstWhere((r) => r?.id == robotId, orElse: () => null);

    final isPlaying = (player.story?.id == story.id) && player.isPlaying;

    return Scaffold(
      backgroundColor: Colors.white,
      // Dùng ExtendBody để phần thân có thể nằm dưới AppBar trong suốt
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: _buildCircleBtn(Iconsax.arrow_left_2, () => Navigator.pop(context)),
        actions: [
          _buildCircleBtn(Iconsax.heart, () {}),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          // 1. PHẦN HIỂN THỊ THỊ GIÁC (60%)
          Expanded(
            flex: 6,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Nền Gradient mờ phía sau
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [const Color(0xFF3354F4).withOpacity(0.8), Colors.white],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                // Bìa truyện đổ bóng 3D
                Hero(
                  tag: 'story-${story.id}',
                  child: Container(
                    height: 300,
                    width: 210,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 30,
                          offset: const Offset(0, 15),
                        )
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.network(story.imgUrl, fit: BoxFit.cover),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. PHẦN ĐIỀU KHIỂN TẬP TRUNG (40%)
          Container(
            padding: const EdgeInsets.fromLTRB(28, 32, 28, 40),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF3354F4).withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, -10),
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tên và thông tin nhanh
                Text(
                  story.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1B2B5A),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Phù hợp cho bé từ ${story.minAge} - ${story.maxAge} tuổi',
                  style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontWeight: FontWeight.w500),
                ),

                const SizedBox(height: 24),

                // Trạng thái Robot (Gọn gàng trong 1 dòng)
                _buildRobotStatusTile(selectedRobot),

                const SizedBox(height: 28),

                // Bộ nút điều khiển chính (Media Style)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildMediaBtn(Iconsax.backward_5_seconds, () {}),
                    const SizedBox(width: 20),
                    _buildPlayBtn(isPlaying, player.isBusy || robotId == null, () {
                      if (isPlaying) _stopPlayback(); else _startPlayback();
                    }),
                    const SizedBox(width: 20),
                    _buildMediaBtn(Iconsax.forward_5_seconds, player.isBusy || robotId == null ? null : _nextPlayback),
                  ],
                ),

                const SizedBox(height: 28),

                // Nút "Robot đọc" và "Auto Next" lồng nhau
                Row(
                  children: [
                    Expanded(
                      child: _buildActionButton(
                        label: _isRobotReading ? 'Dừng Robot' : 'Robot đọc truyện',
                        icon: _isRobotReading ? Iconsax.stop : Iconsax.voice_square,
                        color: _isRobotReading ? Colors.orange : const Color(0xFF4FB987),
                        onTap: _isRobotBusy ? null : (_isRobotReading ? _stopRobotStory : _startRobotStory),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Nút cài đặt nhỏ (Auto Next)
                    _buildMiniActionBtn(
                      player.autoNextEnabled ? Iconsax.repeat5 : Iconsax.repeat,
                      player.autoNextEnabled ? const Color(0xFF3354F4) : Colors.grey,
                          () => player.setAutoNext(!player.autoNextEnabled),
                    ),
                  ],
                ),

                if (_error != null || player.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      _error ?? player.error!,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- UI Components ---

  Widget _buildCircleBtn(IconData icon, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), shape: BoxShape.circle),
      child: IconButton(onPressed: onTap, icon: Icon(icon, color: Colors.black, size: 20)),
    );
  }

  Widget _buildRobotStatusTile(Robot? robot) {
    return InkWell(
      onTap: _pickRobotIdIfNeeded,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F4FF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundImage: NetworkImage(robot?.avatarUrl ?? 'https://i.pravatar.cc/150?img=53'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                robot == null ? 'Bấm để chọn Robot' : 'Đang phát qua: ${robot.name}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF3354F4)),
              ),
            ),
            const Icon(Iconsax.arrow_right_3, size: 16, color: Color(0xFF3354F4)),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayBtn(bool isPlaying, bool disabled, VoidCallback onTap) {
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: disabled ? Colors.grey.shade300 : const Color(0xFF3354F4),
          boxShadow: disabled ? [] : [BoxShadow(color: const Color(0xFF3354F4).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
        ),
        child: Icon(isPlaying ? Iconsax.pause5 : Iconsax.play5, color: Colors.white, size: 36),
      ),
    );
  }

  Widget _buildMediaBtn(IconData icon, VoidCallback? onTap) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: const Color(0xFF1B2B5A), size: 28),
    );
  }

  Widget _buildActionButton({required String label, required IconData icon, required Color color, VoidCallback? onTap}) {
    return ElevatedButton.icon(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      icon: Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildMiniActionBtn(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

  // --- Logic API (Giữ nguyên các hàm của bạn) ---
  Future<void> _startPlayback() async {
    final rid = _resolveRobotId();
    if (rid == null) { _setError('Vui lòng chọn Robot'); return; }
    await context.read<StoryPlayerProvider>().playStory(widget.story, robotId: rid);
  }

  Future<void> _stopPlayback() async => await context.read<StoryPlayerProvider>().stop(robotId: _resolveRobotId() ?? '');
  Future<void> _nextPlayback() async => await context.read<StoryPlayerProvider>().next(robotId: _resolveRobotId() ?? '');

  Future<void> _startRobotStory() async {
    final rid = await _pickRobotIdIfNeeded();
    if (rid == null) return;
    setState(() { _isRobotBusy = true; _error = null; });
    try {
      await _service.sendRobotStoryCommand(robotId: rid, action: 'START', type: 'START_STORY', storyId: widget.story.id, commandPresent: true);
      setState(() => _isRobotReading = true);
    } catch (e) { _setError('Lỗi kết nối Robot'); } finally { setState(() => _isRobotBusy = false); }
  }

  Future<void> _stopRobotStory() async {
    final rid = _resolveRobotId();
    if (rid == null) return;
    setState(() { _isRobotBusy = true; _error = null; });
    try {
      await _service.sendRobotStoryCommand(robotId: rid, action: 'STOP', type: 'STOP_STORY', storyId: widget.story.id, commandPresent: true);
      setState(() => _isRobotReading = false);
    } catch (e) { _setError('Lỗi kết nối Robot'); } finally { setState(() => _isRobotBusy = false); }
  }

  Future<String?> _pickRobotIdIfNeeded() async {
    final rp = context.read<RobotsProvider>();
    if (rp.robots.isEmpty) await rp.loadRobots();
    final rid = await _showRobotPicker(rp.robots, selectedId: rp.selectedRobotId);
    if (rid != null) {
      rp.selectRobot(rp.robots.firstWhere((r) => r.id == rid));
    }
    return rp.selectedRobotId;
  }

  Future<String?> _showRobotPicker(List<Robot> robots, {String? selectedId}) {
    return showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Chọn Robot', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            ...robots.map((r) => ListTile(
              leading: CircleAvatar(backgroundImage: NetworkImage(r.avatarUrl)),
              title: Text(r.name),
              trailing: r.id == selectedId ? const Icon(Icons.check_circle, color: Color(0xFF3354F4)) : null,
              onTap: () => Navigator.pop(ctx, r.id),
            )),
          ],
        ),
      ),
    );
  }
}