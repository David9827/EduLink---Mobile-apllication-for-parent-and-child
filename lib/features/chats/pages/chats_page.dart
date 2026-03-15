import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/chats_provider.dart';
import '../../home/providers/robots_provider.dart';
import '../../home/models/robot.dart';

class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key});
  static const String routeName = '/chats';
  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  final Color primaryBlue = const Color(0xFF3369FF);
  final Color botBubbleColor = const Color(0xFFEFEFEF);
  final Color textDark = const Color(0xFF333333);
  final Color textGrey = const Color(0xFF8696BB);
  final Color bgLightGrey = const Color(0xFFFAFAFA);

  bool _showRobotList = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RobotsProvider>().loadRobots();
    });
  }

  Future<void> _loadMessages() async {
    final robots = context.read<RobotsProvider>();
    final robotId = robots.selectedRobotId;
    if (robotId == null || robotId.isEmpty) return;
    await context.read<ChatsProvider>().loadMessages(
          robotId: robotId,
          page: 0,
          size: 20,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _showRobotList ? _buildRobotListAppBar() : _buildChatAppBar(),
      body: _showRobotList ? _buildRobotPicker() : _buildChatView(),
    );
  }

  PreferredSizeWidget _buildChatAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black87),
        onPressed: () {
          setState(() => _showRobotList = true);
        },
      ),
      title: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Colors.transparent,
            radius: 18,
            backgroundImage: NetworkImage('https://cdn-icons-png.flaticon.com/512/4712/4712139.png'),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ChatGPT',
                style: TextStyle(color: primaryBlue, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 4),
                  const Text('Online', style: TextStyle(color: Color(0xFF22C55E), fontSize: 12)),
                ],
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(icon: const Icon(Icons.volume_up_outlined, color: Colors.black54), onPressed: () {}),
        IconButton(icon: const Icon(Icons.ios_share, color: Colors.black54, size: 20), onPressed: () {}),
        const SizedBox(width: 5),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(color: Colors.grey.shade200, height: 1, thickness: 1),
      ),
    );
  }

  PreferredSizeWidget _buildRobotListAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: const Text(
        'Select a robot',
        style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(color: Colors.grey.shade200, height: 1, thickness: 1),
      ),
    );
  }

  Widget _buildRobotPicker() {
    return Consumer<RobotsProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading && provider.robots.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.error != null && provider.robots.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(provider.error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: provider.loadRobots,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (provider.robots.isEmpty) {
          return const Center(child: Text('No robots found'));
        }
        final selectedId = provider.selectedRobotId;
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: provider.robots.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final robot = provider.robots[index];
            final isSelected = robot.id.isNotEmpty && robot.id == selectedId;
            return _buildRobotCard(
              robot,
              isSelected: isSelected,
              onTap: () async {
                context.read<RobotsProvider>().selectRobot(robot);
                await _loadMessages();
                if (!mounted) return;
                setState(() => _showRobotList = false);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildChatView() {
    return Column(
      children: [
        Expanded(
          child: Builder(
            builder: (context) {
              final provider = context.watch<ChatsProvider>();
              final robotId = context.watch<RobotsProvider>().selectedRobotId;
              if (robotId == null || robotId.isEmpty) {
                return const Center(
                  child: Text('No robot selected. Please choose a robot.'),
                );
              }
              if (provider.isLoading && provider.messages.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (provider.error != null && provider.messages.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(provider.error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadMessages,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              final messages = provider.messages;
              return RefreshIndicator(
                triggerMode: RefreshIndicatorTriggerMode.anywhere,
                onRefresh: _loadMessages,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 20, bottom: 20),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return _buildMessageBubble(
                      text: message.content,
                      isMe: message.isUser,
                    );
                  },
                ),
              );
            },
          ),
        ),
        _buildBottomInput(),
      ],
    );
  }

  Widget _buildRobotCard(Robot robot, {required bool isSelected, required VoidCallback onTap}) {
    final statusColor = _statusColor(robot.status);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: isSelected ? Border.all(color: primaryBlue, width: 1.5) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: bgLightGrey,
              backgroundImage: robot.avatarUrl.isNotEmpty
                  ? NetworkImage(robot.avatarUrl)
                  : const NetworkImage('https://i.pravatar.cc/150?img=53'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    robot.name.isNotEmpty ? robot.name : 'Robot',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    robot.location ?? 'Unknown area',
                    style: TextStyle(color: textGrey, fontSize: 13),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    robot.status,
                    style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    final normalized = status.toLowerCase();
    if (normalized.contains('online') || normalized.contains('active')) {
      return const Color(0xFF22C55E);
    }
    if (normalized.contains('offline') || normalized.contains('idle')) {
      return const Color(0xFF9CA3AF);
    }
    if (normalized.contains('busy') || normalized.contains('error')) {
      return const Color(0xFFF97316);
    }
    return const Color(0xFF4894FE);
  }

  // --- Message bubble ---
  Widget _buildMessageBubble({required String text, required bool isMe}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            const CircleAvatar(
              radius: 12,
              backgroundColor: Colors.transparent,
              backgroundImage: NetworkImage('https://cdn-icons-png.flaticon.com/512/4712/4712139.png'),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: isMe ? primaryBlue : botBubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(0),
                  bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(20),
                ),
              ),
              child: Text(
                text,
                style: TextStyle(
                  color: isMe ? Colors.white : textDark,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            ),
          ),
          if (!isMe) const SizedBox(width: 40),
          if (isMe) const SizedBox(width: 20),
        ],
      ),
    );
  }

  // --- Bottom input ---
  Widget _buildBottomInput() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Write your message',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                border: InputBorder.none,
              ),
            ),
          ),
          Icon(Icons.mic_none, color: Colors.grey.shade400, size: 26),
          const SizedBox(width: 10),
          Icon(Icons.send, color: primaryBlue, size: 26),
        ],
      ),
    );
  }
}
