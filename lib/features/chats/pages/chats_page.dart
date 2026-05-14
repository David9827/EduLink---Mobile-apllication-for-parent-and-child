import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:iconsax/iconsax.dart';
import '../../../shared/widgets/retry_error_state.dart';

import '../providers/chats_provider.dart';
import '../../home/providers/robots_provider.dart';
import '../../home/models/robot.dart';
import 'package:flutter/cupertino.dart';

class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key, this.openRobotId});
  static const String routeName = '/chats';
  final String? openRobotId;
  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> with SingleTickerProviderStateMixin {
  static const String _fallbackRobotName = 'Robot';
  static const String _fallbackRobotAvatarUrl = 'https://cdn-icons-png.flaticon.com/512/4712/4712139.png';
  static const int _pageSize = 20;
  static const double _loadMoreThreshold = 280;

  // Bảng màu hiện đại
  final Color primaryBlue = const Color(0xFF3369FF);
  final Color gradientEnd = const Color(0xFF1A4BCC);
  final Color botBubbleColor = const Color(0xFFF1F5F9);
  final Color textDark = const Color(0xFF1E293B);
  final Color textGrey = const Color(0xFF64748B);
  final Color bgLightGrey = const Color(0xFFF8FAFC);
  final Color selectedCardBg = const Color(0xFFEFF6FF);
  final Color selectedCardBorder = const Color(0xFFBFDBFE);

  final ScrollController _messagesScrollController = ScrollController();
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocusNode = FocusNode();
  bool _isAnchoredLoadMoreRunning = false;
  bool _isRefreshingLatest = false;
  bool _isLatestRefreshRunning = false;
  bool _isSendingMessage = false;

  bool _showRobotList = true;
  AnimationController? _latestRefreshSpinController;
  Timer? _latestMessagesTimer;

  AnimationController get _spinController {
    return _latestRefreshSpinController ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void initState() {
    super.initState();
    _messagesScrollController.addListener(_onMessagesScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await context.read<RobotsProvider>().loadRobots();
      await _openRequestedRobotChat();
    });
  }

  @override
  void dispose() {
    _stopAutoRefreshLatestMessages();
    _latestRefreshSpinController?.dispose();
    _messageController.dispose();
    _messageFocusNode.dispose();
    _messagesScrollController..removeListener(_onMessagesScroll)..dispose();
    super.dispose();
  }

  // =========================================================================
  // LOGIC XỬ LÝ (Giữ nguyên các hàm bổ trợ của bạn)
  // =========================================================================

  Future<void> _loadMessages() async {
    final robots = context.read<RobotsProvider>();
    final robotId = robots.selectedRobotId;
    if (robotId == null || robotId.isEmpty) return;
    await _refreshLatestMessages(robotId: robotId);
  }

  Future<void> _openRequestedRobotChat() async {
    final requestedRobotId = widget.openRobotId?.trim();
    if (requestedRobotId == null || requestedRobotId.isEmpty) {
      return;
    }

    final robotsProvider = context.read<RobotsProvider>();
    final targetRobot = robotsProvider.robots.cast<Robot?>().firstWhere(
          (robot) => robot?.id == requestedRobotId,
          orElse: () => null,
        );

    if (targetRobot != null) {
      robotsProvider.selectRobot(targetRobot);
    } else {
      return;
    }

    await _loadMessages();
    if (!mounted) return;
    setState(() => _showRobotList = false);
    _startAutoRefreshLatestMessages();
  }

  Future<void> _refreshLatestMessages({
    String? robotId,
    bool showIndicator = true,
    bool scrollToLatest = true,
  }) async {
    final resolvedRobotId = robotId ?? context.read<RobotsProvider>().selectedRobotId;
    if (resolvedRobotId == null || resolvedRobotId.isEmpty) return;
    if (_isLatestRefreshRunning) return;
    _isLatestRefreshRunning = true;

    if (showIndicator && mounted) {
      setState(() => _isRefreshingLatest = true);
      _spinController.repeat();
    }

    try {
      final chatsProvider = context.read<ChatsProvider>();
      if (showIndicator) {
        await chatsProvider.loadMessages(
          robotId: resolvedRobotId,
          size: _pageSize,
          reset: true,
        );
      } else {
        await chatsProvider.refreshLatestMessages(
          robotId: resolvedRobotId,
          size: _pageSize,
        );
      }
    } finally {
      _isLatestRefreshRunning = false;
      if (mounted) {
        if (showIndicator) {
          setState(() => _isRefreshingLatest = false);
          _spinController.stop();
          _spinController.reset();
        }
        if (scrollToLatest && _messagesScrollController.hasClients) {
          _messagesScrollController.jumpTo(0);
        }
      }
    }
  }

  void _startAutoRefreshLatestMessages() {
    _latestMessagesTimer?.cancel();
    _latestMessagesTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _showRobotList) return;
      _refreshLatestMessages(showIndicator: false, scrollToLatest: false);
    });
  }

  void _stopAutoRefreshLatestMessages() {
    _latestMessagesTimer?.cancel();
    _latestMessagesTimer = null;
  }

  Future<void> _sendCurrentMessage() async {
    if (_isSendingMessage) return;
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    setState(() => _isSendingMessage = true);
    final chatsProvider = context.read<ChatsProvider>();
    final sent = await chatsProvider.sendChatMessage(
      message: message,
      emotion: 'NEUTRAL',
    );

    if (!mounted) return;
    setState(() => _isSendingMessage = false);

    if (sent) {
      _messageController.clear();
      _messageFocusNode.requestFocus();
      if (_messagesScrollController.hasClients) {
        _messagesScrollController.jumpTo(0);
      }
      return;
    }

    final error = chatsProvider.error ?? 'Failed to send message';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  void _onMessagesScroll() {
    if (_showRobotList || !_messagesScrollController.hasClients) return;
    final position = _messagesScrollController.position;
    if (position.pixels < position.maxScrollExtent - _loadMoreThreshold) return;

    final robotId = context.read<RobotsProvider>().selectedRobotId;
    if (robotId == null || robotId.isEmpty) return;
    _loadMoreMessagesWithAnchor(robotId);
  }

  Future<void> _loadMoreMessagesWithAnchor(String robotId) async {
    if (_isAnchoredLoadMoreRunning || !_messagesScrollController.hasClients) return;
    final chatsProvider = context.read<ChatsProvider>();
    if (chatsProvider.isLoadingMoreMessages || !chatsProvider.hasMoreMessages) return;

    _isAnchoredLoadMoreRunning = true;
    final beforeMaxScrollExtent = _messagesScrollController.position.maxScrollExtent;
    final beforePixels = _messagesScrollController.position.pixels;

    try {
      await chatsProvider.loadMoreMessages(robotId: robotId, size: _pageSize);
    } finally {
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_messagesScrollController.hasClients) {
            final afterMaxScrollExtent = _messagesScrollController.position.maxScrollExtent;
            final delta = afterMaxScrollExtent - beforeMaxScrollExtent;
            if (delta > 0) {
              _messagesScrollController.jumpTo((beforePixels + delta).clamp(0.0, afterMaxScrollExtent));
            }
          }
          _isAnchoredLoadMoreRunning = false;
        });
      }
    }
  }

  // =========================================================================
  // GIAO DIỆN CHÍNH (LỘT XÁC)
  // =========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _showRobotList ? bgLightGrey : Colors.white,
      appBar: _showRobotList ? null : _buildChatAppBar(),
      body: _showRobotList ? _buildRobotSelectionScreen() : _buildChatView(),
    );
  }

  // 1. Màn hình chọn Robot với Header Xanh Gradient
  Widget _buildRobotSelectionScreen() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryBlue, gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER PHẦN TRÊN
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Iconsax.messages_2, color: Colors.white, size: 28),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Iconsax.search_normal, color: Colors.white),
                        style: IconButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.1)),
                      )
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Messages',
                    style: GoogleFonts.poppins(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Select a robot to start your conversation',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      color: Colors.white.withOpacity(0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // DANH SÁCH ROBOT TRONG KHỐI TRẮNG
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: bgLightGrey,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
                  child: _buildRobotPicker(),
                ),
              ),
            ),
          ],
        ),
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
          return RetryErrorState(
            message: provider.error!,
            onRetry: provider.loadRobots,
            title: 'Cannot load robots',
          );
        }
        if (provider.robots.isEmpty) {
          return Center(child: Text('No robots found', style: GoogleFonts.poppins(color: textGrey)));
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
          itemCount: provider.robots.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final robot = provider.robots[index];
            final isSelected = robot.id.isNotEmpty && robot.id == provider.selectedRobotId;
            return _buildRobotCard(
              robot,
              isSelected: isSelected,
              onTap: () async {
                context.read<RobotsProvider>().selectRobot(robot);
                await _loadMessages();
                if (!mounted) return;
                setState(() => _showRobotList = false);
                _startAutoRefreshLatestMessages();
              },
            );
          },
        );
      },
    );
  }

  Widget _buildRobotCard(Robot robot, {required bool isSelected, required VoidCallback onTap}) {
    final statusStyle = _statusPillStyle(robot.status);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? selectedCardBg : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? selectedCardBorder : Colors.transparent, width: 1.5),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: bgLightGrey,
              backgroundImage: NetworkImage(robot.avatarUrl.isNotEmpty ? robot.avatarUrl : _fallbackRobotAvatarUrl),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    robot.name.isNotEmpty ? robot.name : 'Robot',
                    style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: textDark),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    robot.location ?? 'Unknown area',
                    style: GoogleFonts.poppins(color: textGrey, fontSize: 13),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: statusStyle.background, borderRadius: BorderRadius.circular(10)),
              child: Text(
                statusStyle.label,
                style: GoogleFonts.poppins(color: statusStyle.foreground, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 2. Màn hình Chat View
  Widget _buildChatView() {
    return Column(
      children: [
        Expanded(
          child: Consumer2<ChatsProvider, RobotsProvider>(
            builder: (context, chats, robots, _) {
              if (chats.isLoading && chats.messages.isEmpty) return const Center(child: CircularProgressIndicator());

              final messages = chats.messages;
              final robotAvatar = _selectedRobotAvatar(robots);

              return Stack(
                children: [
                  RefreshIndicator(
                    onRefresh: _refreshLatestMessages,
                    child: ListView.builder(
                      controller: _messagesScrollController,
                      reverse: true,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      itemCount: messages.length + (chats.isLoadingMoreMessages ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= messages.length) return const Center(child: CupertinoActivityIndicator());
                        final msg = messages[index];
                        return _buildMessageBubble(text: msg.content, isMe: msg.isUser, robotAvatar: robotAvatar);
                      },
                    ),
                  ),
                  if (_isRefreshingLatest)
                    Positioned(
                      bottom: 20, left: 0, right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(color: textDark, borderRadius: BorderRadius.circular(20)),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CupertinoActivityIndicator(color: Colors.white, radius: 8),
                              SizedBox(width: 8),
                              Text('Updating...', style: TextStyle(color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        _buildBottomInput(),
      ],
    );
  }

  PreferredSizeWidget _buildChatAppBar() {
    final robotsProvider = context.watch<RobotsProvider>();
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Iconsax.arrow_left_2, color: Colors.black87),
        onPressed: () {
          _stopAutoRefreshLatestMessages();
          setState(() => _showRobotList = true);
        },
      ),
      title: Row(
        children: [
          CircleAvatar(radius: 18, backgroundImage: _selectedRobotAvatar(robotsProvider)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_selectedRobotName(robotsProvider), style: TextStyle(color: textDark, fontSize: 16, fontWeight: FontWeight.bold)),
              const Text('Online', style: TextStyle(color: Colors.green, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble({required String text, required bool isMe, required ImageProvider robotAvatar}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(radius: 14, backgroundImage: robotAvatar),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isMe ? primaryBlue : botBubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isMe ? 20 : 0),
                  bottomRight: Radius.circular(isMe ? 0 : 20),
                ),
              ),
              child: Text(text, style: TextStyle(color: isMe ? Colors.white : textDark, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: bgLightGrey, borderRadius: BorderRadius.circular(24)),
              child: TextField(
                controller: _messageController,
                focusNode: _messageFocusNode,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendCurrentMessage(),
                decoration: const InputDecoration(hintText: 'Type message...', border: InputBorder.none),
              ),
            ),
          ),
          const SizedBox(width: 12),
          CircleAvatar(
            backgroundColor: primaryBlue,
            child: IconButton(
              icon: _isSendingMessage
                  ? const CupertinoActivityIndicator(color: Colors.white, radius: 10)
                  : const Icon(Iconsax.send_1, color: Colors.white, size: 20),
              onPressed: _isSendingMessage ? null : _sendCurrentMessage,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // HELPER METHODS
  // =========================================================================

  _StatusPillStyle _statusPillStyle(String status) {
    final s = status.toLowerCase();
    if (s.contains('online') || s.contains('active')) {
      return const _StatusPillStyle(background: Color(0xFFDCFCE7), foreground: Color(0xFF16A34A), label: 'ONLINE');
    }
    return const _StatusPillStyle(background: Color(0xFFF1F5F9), foreground: Color(0xFF64748B), label: 'IDLE');
  }

  Robot? _selectedRobot(RobotsProvider p) => p.robots.cast<Robot?>().firstWhere((r) => r?.id == p.selectedRobotId, orElse: () => null);
  String _selectedRobotName(RobotsProvider p) => _selectedRobot(p)?.name ?? _fallbackRobotName;
  ImageProvider _selectedRobotAvatar(RobotsProvider p) {
    final url = _selectedRobot(p)?.avatarUrl ?? '';
    return NetworkImage(url.isNotEmpty ? url : _fallbackRobotAvatarUrl);
  }
}

class _StatusPillStyle {
  final Color background;
  final Color foreground;
  final String label;
  const _StatusPillStyle({required this.background, required this.foreground, required this.label});
}
