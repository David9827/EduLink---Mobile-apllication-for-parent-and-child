import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';

import '../../../core/services/api_client.dart';
import '../../../shared/widgets/retry_error_state.dart';
import '../../auth/providers/auth_provider.dart';
import '../../chats/pages/chats_page.dart';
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
            child: RetryErrorState(
              message: provider.error!,
              onRetry: provider.loadChildren,
              title: 'Cannot load children',
              retryLabel: 'Retry',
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

  Future<void> _openHistoryForSelectedRobot() async {
    final robotsProvider = context.read<RobotsProvider>();
    var selectedRobotId = robotsProvider.selectedRobotId;

    if (selectedRobotId == null || selectedRobotId.isEmpty) {
      await robotsProvider.loadRobots();
      selectedRobotId = robotsProvider.selectedRobotId;
    }

    if (!mounted) return;
    if (selectedRobotId == null || selectedRobotId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a robot first')),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatsTab(openRobotId: selectedRobotId),
      ),
    );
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

  Future<void> _openCreateChildSheet() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final avatarController = TextEditingController();
    DateTime? birthDate;
    bool isSubmitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            Future<void> onPickBirthDate() async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: sheetContext,
                initialDate: birthDate ?? DateTime(now.year - 5, now.month, now.day),
                firstDate: DateTime(2000),
                lastDate: now,
                builder: (pickerContext, child) {
                  return Theme(
                    data: Theme.of(pickerContext).copyWith(
                      colorScheme: ColorScheme.fromSeed(seedColor: primaryBlue),
                    ),
                    child: child ?? const SizedBox.shrink(),
                  );
                },
              );
              if (picked == null || !sheetContext.mounted) return;
              setModalState(() => birthDate = picked);
            }

            Future<void> onSubmit() async {
              if (isSubmitting) return;
              final form = formKey.currentState;
              if (form == null || !form.validate()) return;
              if (birthDate == null) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Please select birth date')),
                );
                return;
              }

              setModalState(() => isSubmitting = true);

              final y = birthDate!.year.toString().padLeft(4, '0');
              final m = birthDate!.month.toString().padLeft(2, '0');
              final d = birthDate!.day.toString().padLeft(2, '0');
              final birthDateYmd = '$y-$m-$d';

              try {
                final avatarUrl = avatarController.text.trim().isEmpty ? null : avatarController.text.trim();
                await this.context.read<ChildrenProvider>().createChild(
                  name: nameController.text.trim(),
                  birthDate: birthDateYmd,
                  avatarUrl: avatarUrl,
                );
                if (!mounted || !sheetContext.mounted) return;
                Navigator.of(sheetContext).pop();
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Child added successfully')),
                );
              } on ApiException catch (error) {
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text(error.userFacingMessage)),
                );
              } catch (error) {
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text('Cannot add child: $error')),
                );
              } finally {
                if (sheetContext.mounted) {
                  setModalState(() => isSubmitting = false);
                }
              }
            }

            final insets = MediaQuery.of(modalContext).viewInsets.bottom;
            final birthDateText = birthDate == null
                ? 'Select birth date'
                : '${birthDate!.day.toString().padLeft(2, '0')}/${birthDate!.month.toString().padLeft(2, '0')}/${birthDate!.year}';

            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, insets + 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Form(
                        key: formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Container(
                                width: 44,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD1D5DB),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF4894FE), Color(0xFF1D4ED8)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: Colors.white24,
                                    child: Icon(Icons.person_add_alt_1, color: Colors.white),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Add Child',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _buildSheetInput(
                              controller: nameController,
                              label: 'Child name',
                              hint: 'Example: Be Na',
                              icon: Icons.badge_outlined,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Name is required';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildSheetInput(
                              controller: avatarController,
                              label: 'Avatar URL',
                              hint: 'https://example.com/child.png',
                              icon: Icons.image_outlined,
                              keyboardType: TextInputType.url,
                              validator: (value) {
                                final trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) return null;
                                final uri = Uri.tryParse(trimmed);
                                if (uri == null || (!uri.hasScheme || !uri.hasAuthority)) {
                                  return 'Avatar URL is invalid';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Birth date',
                              style: TextStyle(
                                color: textGrey,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: onPickBirthDate,
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                decoration: BoxDecoration(
                                  color: bgLightGrey,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFFE5E7EB)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.cake_outlined, size: 20, color: Color(0xFF64748B)),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        birthDateText,
                                        style: TextStyle(
                                          color: birthDate == null ? const Color(0xFF94A3B8) : textBlack,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const Icon(Icons.calendar_month, size: 18, color: Color(0xFF64748B)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: isSubmitting ? null : onSubmit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryBlue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 15),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: isSubmitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.2,
                                        ),
                                      )
                                    : const Text(
                                        'Create Child',
                                        style: TextStyle(fontWeight: FontWeight.w700),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openCreateRobotSheet() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final deviceKeyController = TextEditingController();
    final imageController = TextEditingController();
    final volumeController = TextEditingController(text: '60');
    bool isSubmitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            Future<void> onSubmit() async {
              if (isSubmitting) return;
              final form = formKey.currentState;
              if (form == null || !form.validate()) return;

              setModalState(() => isSubmitting = true);

              try {
                final imgUrl = imageController.text.trim().isEmpty ? null : imageController.text.trim();
                await this.context.read<RobotsProvider>().createRobot(
                  name: nameController.text.trim(),
                  deviceKey: deviceKeyController.text.trim(),
                  imgUrl: imgUrl,
                  volume: int.parse(volumeController.text.trim()),
                );
                if (!mounted || !sheetContext.mounted) return;
                Navigator.of(sheetContext).pop();
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Robot added successfully')),
                );
              } on ApiException catch (error) {
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text(error.userFacingMessage)),
                );
              } catch (error) {
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text('Cannot add robot: $error')),
                );
              } finally {
                if (sheetContext.mounted) {
                  setModalState(() => isSubmitting = false);
                }
              }
            }

            final insets = MediaQuery.of(modalContext).viewInsets.bottom;

            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, insets + 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Form(
                        key: formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Container(
                                width: 44,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD1D5DB),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF2CB67D), Color(0xFF15803D)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: Colors.white24,
                                    child: Icon(Iconsax.story5, color: Colors.white),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Add Robot',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _buildSheetInput(
                              controller: nameController,
                              label: 'Robot name',
                              hint: 'Example: Robot A',
                              icon: Icons.smart_toy_outlined,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Robot name is required';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildSheetInput(
                              controller: deviceKeyController,
                              label: 'Device key',
                              hint: 'Example: esp32-001',
                              icon: Icons.key_outlined,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Device key is required';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildSheetInput(
                              controller: imageController,
                              label: 'Image URL',
                              hint: 'https://example.com/robot.png',
                              icon: Icons.image_outlined,
                              keyboardType: TextInputType.url,
                              validator: (value) {
                                final trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) return null;
                                final uri = Uri.tryParse(trimmed);
                                if (uri == null || (!uri.hasScheme || !uri.hasAuthority)) {
                                  return 'Image URL is invalid';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildSheetInput(
                              controller: volumeController,
                              label: 'Volume (0-100)',
                              hint: '60',
                              icon: Icons.volume_up_outlined,
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Volume is required';
                                }
                                final volume = int.tryParse(value.trim());
                                if (volume == null) return 'Volume must be a number';
                                if (volume < 0 || volume > 100) return 'Volume must be from 0 to 100';
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: isSubmitting ? null : onSubmit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF15803D),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 15),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: isSubmitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.2,
                                        ),
                                      )
                                    : const Text(
                                        'Create Robot',
                                        style: TextStyle(fontWeight: FontWeight.w700),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSheetInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF64748B), size: 20),
        filled: true,
        fillColor: bgLightGrey,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primaryBlue, width: 1.3),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
        _buildCategoryItem(Iconsax.book_saved, 'History', onTap: _openHistoryForSelectedRobot),
        _buildCategoryItem(
          Icons.person_add_alt_1,
          'Child',
          onTap: _openCreateChildSheet,
        ),
        _buildCategoryItem(Icons.link, 'Link'),
        _buildCategoryItem(
          Iconsax.story5,
          'Robot',
          onTap: _openCreateRobotSheet,
        ),
      ],
    );
  }

  Widget _buildCategoryItem(IconData icon, String label, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(40),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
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
        ),
      ),
    );
  }

  String _shortRobotId(String id) {
    if (id.isEmpty) return 'No ID';
    final maxLength = id.length < 6 ? id.length : 6;
    return 'ID: ${id.substring(0, maxLength)}';
  }

  Widget _buildRobotsSection() {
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
            retryLabel: 'Retry',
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
                  _shortRobotId(robot.id),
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
