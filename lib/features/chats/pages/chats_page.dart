import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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

class _ChatsTabState extends State<ChatsTab>
    with SingleTickerProviderStateMixin {
  static const int _pageSize = 20;
  static const double _loadMoreThreshold = 280;
  final Color primaryBlue = const Color(0xFF3369FF);
  final Color botBubbleColor = const Color(0xFFEFEFEF);
  final Color textDark = const Color(0xFF333333);
  final Color textGrey = const Color(0xFF8696BB);
  final Color bgLightGrey = const Color(0xFFFAFAFA);
  final Color selectedCardBg = const Color(0xFFF1F7FF);
  final Color selectedCardBorder = const Color(0xFFAFCBFF);
  final ScrollController _messagesScrollController = ScrollController();
  bool _isAnchoredLoadMoreRunning = false;
  bool _isRefreshingLatest = false;
  static const double _bottomSwipeUpRefreshMinDistance = 28;
  static const double _bottomSwipeUpRefreshMaxDistance = 260;
  bool _startedPointerAtLatestEdge = false;
  double? _pointerStartDy;
  double _pointerDeltaDy = 0;
  AnimationController? _latestRefreshSpinController;

  AnimationController get _spinController {
    return _latestRefreshSpinController ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  bool _showRobotList = true;

  @override
  void initState() {
    super.initState();
    _messagesScrollController.addListener(_onMessagesScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RobotsProvider>().loadRobots();
    });
  }

  @override
  void dispose() {
    _latestRefreshSpinController?.dispose();
    _messagesScrollController
      ..removeListener(_onMessagesScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    final robots = context.read<RobotsProvider>();
    final robotId = robots.selectedRobotId;
    if (robotId == null || robotId.isEmpty) return;
    await _refreshLatestMessages(robotId: robotId);
  }

  Future<void> _refreshLatestMessages({String? robotId}) async {
    final resolvedRobotId =
        robotId ?? context.read<RobotsProvider>().selectedRobotId;
    if (resolvedRobotId == null || resolvedRobotId.isEmpty) {
      return;
    }
    if (_isRefreshingLatest) {
      return;
    }

    _setRefreshingLatest(true);
    try {
      await context.read<ChatsProvider>().loadMessages(
        robotId: resolvedRobotId,
        size: _pageSize,
        reset: true,
      );
    } finally {
      if (!mounted) {
        _setRefreshingLatest(false);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_messagesScrollController.hasClients) {
            _messagesScrollController.jumpTo(0);
          }
          _setRefreshingLatest(false);
        });
      }
    }
  }

  void _setRefreshingLatest(bool value) {
    if (_isRefreshingLatest == value) {
      return;
    }
    if (mounted) {
      setState(() => _isRefreshingLatest = value);
    } else {
      _isRefreshingLatest = value;
    }
    if (value) {
      _spinController.repeat();
    } else {
      _latestRefreshSpinController
        ?..stop()
        ..reset();
    }
  }

  void _onMessagesPointerDown(PointerDownEvent event) {
    if (_showRobotList || !_messagesScrollController.hasClients) {
      _resetSwipeUpRefreshGesture();
      return;
    }
    _startedPointerAtLatestEdge = _messagesScrollController.position.pixels <= 2;
    _pointerStartDy = event.position.dy;
    _pointerDeltaDy = 0;
  }

  void _onMessagesPointerMove(PointerMoveEvent event) {
    final startDy = _pointerStartDy;
    if (startDy == null) {
      return;
    }
    _pointerDeltaDy = event.position.dy - startDy;
  }

  void _onMessagesPointerUp(PointerUpEvent event) {
    _tryRefreshByBottomSwipeUp();
    _resetSwipeUpRefreshGesture();
  }

  void _onMessagesPointerCancel(PointerCancelEvent event) {
    _resetSwipeUpRefreshGesture();
  }

  void _tryRefreshByBottomSwipeUp() {
    if (!_startedPointerAtLatestEdge) {
      return;
    }
    if (_isRefreshingLatest || _isAnchoredLoadMoreRunning) {
      return;
    }
    final isSwipeUpShort =
        _pointerDeltaDy <= -_bottomSwipeUpRefreshMinDistance &&
        _pointerDeltaDy >= -_bottomSwipeUpRefreshMaxDistance;
    if (!isSwipeUpShort) {
      return;
    }
    _refreshLatestMessages();
  }

  void _resetSwipeUpRefreshGesture() {
    _startedPointerAtLatestEdge = false;
    _pointerStartDy = null;
    _pointerDeltaDy = 0;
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
    if (_isAnchoredLoadMoreRunning || !_messagesScrollController.hasClients) {
      return;
    }

    final chatsProvider = context.read<ChatsProvider>();
    if (chatsProvider.isLoadingMoreMessages || !chatsProvider.hasMoreMessages) {
      return;
    }

    _isAnchoredLoadMoreRunning = true;
    final beforeMaxScrollExtent = _messagesScrollController.position.maxScrollExtent;
    final beforePixels = _messagesScrollController.position.pixels;

    try {
      await chatsProvider.loadMoreMessages(robotId: robotId, size: _pageSize);
    } finally {
      if (!mounted) {
        _isAnchoredLoadMoreRunning = false;
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_messagesScrollController.hasClients) {
            _isAnchoredLoadMoreRunning = false;
            return;
          }

          final afterMaxScrollExtent = _messagesScrollController.position.maxScrollExtent;
          final delta = afterMaxScrollExtent - beforeMaxScrollExtent;
          if (delta > 0) {
            final target = (beforePixels + delta).clamp(0.0, afterMaxScrollExtent);
            _messagesScrollController.jumpTo(target);
          }
          _isAnchoredLoadMoreRunning = false;
        });
      }
    }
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
            backgroundImage: NetworkImage(
              'https://cdn-icons-png.flaticon.com/512/4712/4712139.png',
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ChatGPT',
                style: TextStyle(
                  color: primaryBlue,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF22C55E),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Online',
                    style: TextStyle(color: Color(0xFF22C55E), fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.volume_up_outlined, color: Colors.black54),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.ios_share, color: Colors.black54, size: 20),
          onPressed: () {},
        ),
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
      toolbarHeight: 62,
      titleSpacing: 20,
      title: Text(
        'Select a robot',
        style: GoogleFonts.poppins(
          color: Colors.black87,
          fontWeight: FontWeight.w700,
          fontSize: 22,
        ),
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
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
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
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_messagesScrollController.hasClients) {
                    _messagesScrollController.jumpTo(0);
                  }
                });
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
              return Stack(
                children: [
                  RefreshIndicator(
                    triggerMode: RefreshIndicatorTriggerMode.anywhere,
                    onRefresh: _refreshLatestMessages,
                    child: Listener(
                      onPointerDown: _onMessagesPointerDown,
                      onPointerMove: _onMessagesPointerMove,
                      onPointerUp: _onMessagesPointerUp,
                      onPointerCancel: _onMessagesPointerCancel,
                      child: ListView.builder(
                        controller: _messagesScrollController,
                        reverse: true,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 20, bottom: 20),
                        itemCount:
                            messages.length +
                            (provider.isLoadingMoreMessages ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= messages.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          }
                          final message = messages[index];
                          return _buildMessageBubble(
                            text: message.content,
                            isMe: message.isUser,
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 8,
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: _isRefreshingLatest ? 1 : 0,
                        child: Center(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  RotationTransition(
                                    turns: _spinController,
                                    child: Icon(
                                      Icons.refresh_rounded,
                                      size: 16,
                                      color: primaryBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Đang cập nhật...',
                                    style: TextStyle(
                                      color: textDark,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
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

  Widget _buildRobotCard(
    Robot robot, {
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final statusStyle = _statusPillStyle(robot.status);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: isSelected ? selectedCardBg : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected ? selectedCardBorder : Colors.transparent,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.055),
                  blurRadius: 26,
                  spreadRadius: 1.5,
                  offset: const Offset(0, 10),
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
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        robot.location ?? 'Unknown area',
                        style: GoogleFonts.poppins(
                          color: textGrey,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusStyle.background,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    statusStyle.label,
                    style: GoogleFonts.poppins(
                      color: statusStyle.foreground,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isSelected)
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                height: 20,
                width: 20,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F0FF),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFF8DB3FF)),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: Color(0xFF5C88F8),
                ),
              ),
            ),
        ],
      ),
    );
  }

  _StatusPillStyle _statusPillStyle(String status) {
    final normalized = status.toLowerCase();
    if (normalized.contains('online') || normalized.contains('active')) {
      return _StatusPillStyle(
        background: const Color(0xFFE8F5E9),
        foreground: const Color(0xFF2E7D32),
        label: normalized.contains('active') ? 'ACTIVE' : 'ONLINE',
      );
    }
    if (normalized.contains('offline') || normalized.contains('idle')) {
      return const _StatusPillStyle(
        background: Color(0xFFF3F4F6),
        foreground: Color(0xFF5F6775),
        label: 'IDLE',
      );
    }
    if (normalized.contains('busy') || normalized.contains('error')) {
      return const _StatusPillStyle(
        background: Color(0xFFFFF4EA),
        foreground: Color(0xFFB45309),
        label: 'BUSY',
      );
    }
    return _StatusPillStyle(
      background: const Color(0xFFF3F4F6),
      foreground: const Color(0xFF5F6775),
      label: status.trim().isEmpty ? 'UNKNOWN' : status.trim().toUpperCase(),
    );
  }

  // --- Message bubble ---
  Widget _buildMessageBubble({required String text, required bool isMe}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            const CircleAvatar(
              radius: 12,
              backgroundColor: Colors.transparent,
              backgroundImage: NetworkImage(
                'https://cdn-icons-png.flaticon.com/512/4712/4712139.png',
              ),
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
                  bottomLeft: isMe
                      ? const Radius.circular(20)
                      : const Radius.circular(0),
                  bottomRight: isMe
                      ? const Radius.circular(0)
                      : const Radius.circular(20),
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
            color: Colors.black.withValues(alpha: 0.08),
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

class _StatusPillStyle {
  const _StatusPillStyle({
    required this.background,
    required this.foreground,
    required this.label,
  });

  final Color background;
  final Color foreground;
  final String label;
}
