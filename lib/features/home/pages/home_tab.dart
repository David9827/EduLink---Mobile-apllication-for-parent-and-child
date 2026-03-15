import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/providers/auth_provider.dart';
import '../models/child_profile.dart';
import '../models/robot.dart';
import '../providers/children_provider.dart';
import '../providers/robots_provider.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final Color primaryBlue = const Color(0xFF4894FE);
  final Color textBlack = const Color(0xFF0D1B34);
  final Color textGrey = const Color(0xFF8696BB);
  final Color bgLightGrey = const Color(0xFFFAFAFA);

  Timer? _childRotateTimer;
  int _childIndex = 0;
  final GlobalKey _childBoxKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RobotsProvider>().loadRobots();
      context.read<ChildrenProvider>().loadChildren();
    });
  }

  @override
  void dispose() {
    _childRotateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final displayName = (user?.fullName ?? '').isNotEmpty
        ? user!.fullName
        : ((user?.displayName ?? '').isNotEmpty ? user!.displayName : 'User');

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await context.read<ChildrenProvider>().loadChildren();
            await context.read<RobotsProvider>().loadRobots();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(displayName),
                const SizedBox(height: 30),
                _buildChildrenSection(),
                const SizedBox(height: 25),
                _buildSearchBar(),
                const SizedBox(height: 25),
                _buildCategories(),
                const SizedBox(height: 30),
                Text(
                  'List Robot',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textBlack,
                  ),
                ),
                const SizedBox(height: 15),
                _buildRobotsSection(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String displayName) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hello,', style: TextStyle(color: textGrey, fontSize: 16)),
            const SizedBox(height: 4),
            Text(
              'Hi $displayName',
              style: TextStyle(
                color: textBlack,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Container(
          width: 50,
          height: 50,
          decoration: const BoxDecoration(
            color: Color(0xFF4894FE),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0xFFFFB272),
                offset: Offset(-5, 0),
              )
            ],
          ),
          child: const Center(
            child: Icon(Icons.sentiment_satisfied_alt, color: Colors.white, size: 28),
          ),
        ),
      ],
    );
  }

  Widget _buildChildrenSection() {
    return Consumer<ChildrenProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading && provider.children.isEmpty) {
          return _buildChildrenCard(
            child: const Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }
        if (provider.error != null && provider.children.isEmpty) {
          return _buildChildrenCard(
            child: Column(
              children: [
                Text(
                  provider.error!,
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: provider.loadChildren,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (provider.children.isEmpty) {
          return _buildChildrenCard(
            child: const Text(
              'No children found',
              style: TextStyle(color: Colors.white),
            ),
          );
        }

        _startChildRotation(provider.children.length);
        final index = _childIndex % provider.children.length;
        final child = provider.children[index];

        return GestureDetector(
          onTap: () => _nextChild(provider.children.length),
          onLongPress: () => _showChildPreview(context, child),
          child: Container(
            key: _childBoxKey,
            child: _buildChildrenCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundImage: child.avatarUrl.isNotEmpty
                            ? NetworkImage(child.avatarUrl)
                            : const NetworkImage('https://i.pravatar.cc/150?img=11'),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              child.name.isNotEmpty ? child.name : 'Child',
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Child profile',
                              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      if (provider.children.length > 1)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            '${index + 1}/${provider.children.length}',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        )
                      else
                        const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Divider(color: Colors.white.withOpacity(0.2), thickness: 1),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      const Icon(Icons.person_outline, color: Colors.white, size: 19),
                      const SizedBox(width: 8),
                      Text(
                        child.name.isNotEmpty ? child.name : 'Child',
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      const Icon(Icons.cake_outlined, color: Colors.white, size: 19),
                      const SizedBox(width: 8),
                      Text(
                        child.age != null ? '${child.age} tuổi' : 'Chưa có tuổi',
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChildrenCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: primaryBlue,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }

  void _startChildRotation(int total) {
    if (total <= 1) {
      _childRotateTimer?.cancel();
      return;
    }
    if (_childRotateTimer != null && _childRotateTimer!.isActive) {
      return;
    }
    _childRotateTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      _nextChild(total);
    });
  }

  void _nextChild(int total) {
    if (total <= 1) return;
    setState(() {
      _childIndex = (_childIndex + 1) % total;
    });
  }

  void _showChildPreview(BuildContext context, ChildProfile child) {
    final user = context.read<AuthProvider>().currentUser;
    final renderBox = _childBoxKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final size = renderBox.size;
    final offset = renderBox.localToGlobal(Offset.zero);

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'ChildPreview',
      barrierColor: Colors.black.withOpacity(0.15),
      transitionDuration: const Duration(milliseconds: 120),
      pageBuilder: (context, anim1, anim2) {
        return Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Positioned(
                left: 16,
                right: 16,
                top: offset.dy + size.height + 8,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundImage: child.avatarUrl.isNotEmpty
                                  ? NetworkImage(child.avatarUrl)
                                  : const NetworkImage('https://i.pravatar.cc/150?img=32'),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    child.name.isNotEmpty ? child.name : 'Child',
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    child.age != null ? '${child.age} tuổi' : 'Chưa có tuổi',
                                    style: const TextStyle(color: Color(0xFF6B7280)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildPreviewRow(
                          'Phụ huynh',
                          (user?.fullName ?? '').isNotEmpty ? user!.fullName : 'Chưa cập nhật',
                        ),
                        _buildPreviewRow(
                          'Email',
                          (user?.email ?? '').isNotEmpty ? user!.email : 'Chưa cập nhật',
                        ),
                        _buildPreviewRow('Sở thích', 'Chưa cập nhật'),
                        _buildPreviewRow('Trường học', 'Chưa cập nhật'),
                        _buildPreviewRow('Ghi chú', 'Chưa cập nhật'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPreviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: bgLightGrey,
        borderRadius: BorderRadius.circular(15),
      ),
      child: TextField(
        decoration: InputDecoration(
          icon: Icon(Icons.search, color: textGrey, size: 24),
          hintText: 'Search robot or conversation',
          hintStyle: TextStyle(color: textGrey, fontSize: 15),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildCategories() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildCategoryItem(Icons.ac_unit, 'Weather'),
        _buildCategoryItem(Icons.person_add_alt_1, 'Child'),
        _buildCategoryItem(Icons.link, 'Medicine'),
        _buildCategoryItem(Icons.local_hospital_outlined, 'Hospital'),
      ],
    );
  }

  Widget _buildCategoryItem(IconData icon, String label) {
    return Column(
      children: [
        Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            color: bgLightGrey,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: primaryBlue, size: 28),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: TextStyle(color: textGrey, fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildRobotsSection() {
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
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: provider.loadRobots,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (provider.robots.isEmpty) {
          return const Text('No robots found');
        }
        final selectedRobotId = provider.selectedRobotId;
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: provider.robots.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final robot = provider.robots[index];
            return _buildRobotCard(
              robot,
              isSelected: robot.id.isNotEmpty && robot.id == selectedRobotId,
              onTap: () => context.read<RobotsProvider>().selectRobot(robot),
            );
          },
        );
      },
    );
  }

  Widget _buildRobotCard(Robot robot, {required bool isSelected, required VoidCallback onTap}) {
    final statusColor = _statusColor(robot.status);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: isSelected ? Border.all(color: primaryBlue, width: 1.5) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: bgLightGrey,
                  backgroundImage: robot.avatarUrl.isNotEmpty
                      ? NetworkImage(robot.avatarUrl)
                      : const NetworkImage('https://i.pravatar.cc/150?img=53'),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        robot.name.isNotEmpty ? robot.name : 'Robot',
                        style: TextStyle(color: textBlack, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        robot.location ?? 'Unknown area',
                        style: TextStyle(color: textGrey, fontSize: 14),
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
            const SizedBox(height: 12),
            Divider(color: bgLightGrey, thickness: 1.5),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.bolt, color: Color(0xFFFEB052), size: 18),
                const SizedBox(width: 8),
                Text(
                  robot.battery != null ? '${robot.battery}% battery' : 'Battery unknown',
                  style: const TextStyle(color: Color(0xFFFEB052), fontSize: 13),
                ),
                const Spacer(),
                const Icon(Icons.info_outline, color: Color(0xFF4894FE), size: 18),
                const SizedBox(width: 8),
                Text(
                  robot.id.isNotEmpty ? 'ID: ${robot.id.substring(0, 6)}' : 'No ID',
                  style: const TextStyle(color: Color(0xFF4894FE), fontSize: 13),
                ),
              ],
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
}
