import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';

import '../providers/profile_provider.dart';
import 'edit_profile_page.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/pages/login_page.dart';
import '../../../shared/widgets/retry_error_state.dart';

class ProfilesTab extends StatefulWidget {
  const ProfilesTab({super.key});
  static const String routeName = "/profile";

  @override
  State<ProfilesTab> createState() => _ProfilesTabState();
}

class _ProfilesTabState extends State<ProfilesTab> {
  // Bảng màu hiện đại (Modern Palette)
  final Color primaryBlue = const Color(0xFF3354F4);
  final Color bgLight = const Color(0xFFF8FAFC);
  final Color textDark = const Color(0xFF1E293B);
  final Color textGrey = const Color(0xFF64748B);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfilesProvider>().fetchProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfilesProvider>();
    final profile = provider.profile;

    if (provider.isLoading && profile == null) {
      return Scaffold(backgroundColor: bgLight, body: const Center(child: CircularProgressIndicator()));
    }

    if (provider.error != null && profile == null) {
      return Scaffold(
        backgroundColor: bgLight,
        body: RetryErrorState(
          message: provider.error!,
          onRetry: provider.fetchProfile,
          title: 'Cannot load profile',
          retryLabel: 'Retry',
        ),
      );
    }

    return Scaffold(
      backgroundColor: bgLight,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(), // Hiệu ứng cuộn mượt kiểu iOS
        child: Column(
          children: [
            // 1. KHU VỰC HEADER (Cover & Avatar)
            _buildHeaderSection(profile),

            // 2. KHU VỰC THÔNG TIN (Tên, Bio, Email)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Text(
                    _buildDisplayName(profile?.fullName),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: textDark,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),

                  // Role Badge
                  if (_hasRole(profile?.role))
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        profile!.role.trim().toUpperCase(),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: primaryBlue,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),

                  const SizedBox(height: 16),

                  // Email & Bio
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Iconsax.sms, color: textGrey, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        profile?.email ?? 'No email provided',
                        style: GoogleFonts.inter(color: textGrey, fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _buildBioText(profile?.bio, profile?.fullName),
                    style: GoogleFonts.inter(color: textDark.withOpacity(0.7), fontSize: 14, height: 1.5),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24),

                  // 3. KHU VỰC THỐNG KÊ (Stats Card)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 10))],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStatItem('122', 'Followers'),
                        _buildDivider(),
                        _buildStatItem('67', 'Following'),
                        _buildDivider(),
                        _buildStatItem('37K', 'Likes'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 4. KHU VỰC ACTION BUTTONS
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.of(context).pushNamed(EditProfilePage.routeName),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          icon: const Icon(Iconsax.edit_2, size: 18),
                          label: Text('Edit Profile', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: textDark,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
                          ),
                          icon: const Icon(Iconsax.user_add, size: 18),
                          label: Text('Add Friends', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),

            // 5. KHU VỰC TABS (Photos & Likes)
            _buildTabsSection(),

            const SizedBox(height: 40),

            // Nút Logout nằm gọn gàng ở cuối
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextButton.icon(
                onPressed: () async {
                  final auth = context.read<AuthProvider>();
                  try {
                    await auth.signOut().timeout(const Duration(seconds: 10));
                  } on TimeoutException {
                    auth.forceLocalSignOut();
                  } catch (_) {
                    auth.forceLocalSignOut();
                  }
                  if (!context.mounted) return;
                  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (route) => false,
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFEF4444), // Đỏ nhạt
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Iconsax.logout, size: 20),
                label: Text('Sign Out', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildHeaderSection(dynamic profile) {
    return SizedBox(
      height: 280, // Tăng chiều cao để cover rộng hơn
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Cover Photo (Tràn viền trên)
          Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: 220,
              width: double.infinity,
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: NetworkImage('https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?q=80&w=1000&auto=format&fit=crop'),
                  fit: BoxFit.cover,
                ),
              ),
              // Lớp phủ đen mờ để cover không bị chói
              child: Container(color: Colors.black.withOpacity(0.2)),
            ),
          ),

          // Avatar đè lên Cover
          Container(
            padding: const EdgeInsets.all(6), // Viền ngoài cùng (Màu nền)
            decoration: const BoxDecoration(color: Color(0xFFF8FAFC), shape: BoxShape.circle),
            child: Container(
              padding: const EdgeInsets.all(4), // Viền xanh
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: primaryBlue, width: 2)),
              child: CircleAvatar(
                radius: 56,
                backgroundColor: Colors.grey.shade200,
                backgroundImage: NetworkImage((profile?.avatarUrl ?? '').isNotEmpty ? profile!.avatarUrl : 'https://i.pravatar.cc/300?img=44'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String number, String label) {
    return Column(
      children: [
        Text(number, style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: textDark)),
        const SizedBox(height: 4),
        Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: textGrey)),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(height: 40, width: 1, color: Colors.grey.shade200);
  }

  Widget _buildTabsSection() {
    return Container(
      height: 400,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const SizedBox(height: 16),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: bgLight, borderRadius: BorderRadius.circular(16)),
              child: TabBar(
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
                ),
                labelColor: textDark,
                unselectedLabelColor: textGrey,
                labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14),
                tabs: const [Tab(text: 'Photos'), Tab(text: 'Likes')],
              ),
            ),
            Expanded(
              child: TabBarView(
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildPhotoGrid(),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Iconsax.heart5, size: 48, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text('No liked photos yet.', style: GoogleFonts.inter(color: textGrey, fontWeight: FontWeight.w500)),
                      ],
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

  Widget _buildPhotoGrid() {
    final List<String> imageUrls = [
      'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?q=80&w=400&auto=format&fit=crop',
      'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?q=80&w=400&auto=format&fit=crop',
      'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?q=80&w=400&auto=format&fit=crop',
      'https://images.unsplash.com/photo-1593696140826-c58b021acf8b?q=80&w=400&auto=format&fit=crop',
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(24),
      physics: const NeverScrollableScrollPhysics(), // Tắt cuộn của Grid để cuộn theo SingleChildScrollView bên ngoài
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, // Đổi thành 2 cột cho ảnh to và đẹp hơn
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1, // Ảnh vuông
      ),
      itemCount: imageUrls.length,
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.network(imageUrls[index], fit: BoxFit.cover),
          ),
        );
      },
    );
  }

  // --- LOGIC HELPER ---
  String _buildDisplayName(String? name) => (name == null || name.trim().isEmpty) ? 'Unknown User' : name.trim();
  bool _hasRole(String? role) => role != null && role.trim().isNotEmpty;
  String _buildBioText(String? bio, String? name) {
    if (bio != null && bio.trim().isNotEmpty) return bio.trim();
    return 'Hello! I am ${name?.trim() ?? 'a new user'}. I love learning and connecting with others.';
  }
}
