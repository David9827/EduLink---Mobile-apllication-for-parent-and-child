import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/profile_provider.dart';

class ProfilesTab extends StatefulWidget {
  const ProfilesTab({super.key});
  static const String routeName = "/profile";

  @override
  State<ProfilesTab> createState() => _ProfilesTabState();
}

class _ProfilesTabState extends State<ProfilesTab> {
  // Khai b?o m?u s?c ch? ??o
  final Color primaryBlue = const Color(0xFF4894FE); // M?u xanh t?m ??m c?a text v? n?t
  final Color textGrey = const Color(0xFF7D7D7D); // M?u x?m c?a text ph?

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
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.error != null && profile == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: provider.fetchProfile,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. KHU VỰC ẢNH BÌA VÀ AVATAR (Dùng Stack để xếp chồng)
            SizedBox(
              height: 300, // Tổng chiều cao của khu vực header này
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  // Ảnh bìa cắt lượn sóng
                  ClipPath(
                    clipper: CurveClipper(),
                    child: Container(
                      height: 240,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        image: DecorationImage(
                          // Dùng ảnh nội thất làm cover
                          image: NetworkImage('https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?q=80&w=1000&auto=format&fit=crop'),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),

                  // Avatar nằm đè lên ranh giới (Positioned đẩy xuống dưới)
                  Positioned(
                    top: 160, // Căn vị trí từ trên xuống sao cho nửa trên nửa dưới
                    child: Container(
                      padding: const EdgeInsets.all(4), // Độ dày của viền trắng
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(3), // Độ dày của viền xanh nhạt
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF4894FE), width: 1.5),
                        ),
                        child: CircleAvatar(
                          radius: 55,
                          backgroundImage: NetworkImage(
                            (profile?.avatarUrl ?? '').isNotEmpty
                                ? profile!.avatarUrl
                                : 'https://i.pravatar.cc/300?img=44',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. THÔNG TIN NGƯỜI DÙNG
            Text(
              profile?.fullName ?? 'Unknown User',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryBlue),
            ),
            const SizedBox(height: 5),
            Text(
              profile?.role ?? '',
              style: TextStyle(fontSize: 14, color: textGrey),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.email, color: textGrey, size: 18),
                const SizedBox(width: 4),
                Text(profile?.email ?? '', style: TextStyle(color: textGrey, fontSize: 14)),
              ],
            ),
            const SizedBox(height: 25),

            // 3. CHỈ SỐ (Followers, Following, Likes)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatColumn('122', 'followers'),
                _buildStatColumn('67', 'following'),
                _buildStatColumn('37K', 'likes'),
              ],
            ),
            const SizedBox(height: 25),

            // 4. NÚT BẤM (Edit profile & Add friends)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text('Edit profile', style: TextStyle(fontSize: 15)),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text('Add friends', style: TextStyle(fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // 5. TABS (Photos & Likes) VÀ LƯỚI ẢNH (Dùng DefaultTabController)
            SizedBox(
              height: 400, // Cấp chiều cao cố định cho khu vực Tab để GridView không bị lỗi bọc
              child: DefaultTabController(
                length: 2,
                child: Column(
                  children: [
                    TabBar(
                      indicatorColor: primaryBlue, // Màu gạch chân
                      labelColor: primaryBlue, // Màu chữ khi chọn
                      unselectedLabelColor: textGrey, // Màu chữ khi không chọn
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      dividerColor: Colors.grey.shade300, // Vạch kẻ mờ dưới tab
                      tabs: const [
                        Tab(text: 'Photos'),
                        Tab(text: 'Likes'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          // Tab 1: Photos (Lưới ảnh)
                          _buildPhotoGrid(),
                          // Tab 2: Likes (Chỉ là text mẫu)
                          const Center(child: Text('No liked photos yet.')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Hàm hỗ trợ tạo cột chỉ số ---
  Widget _buildStatColumn(String number, String label) {
    return Column(
      children: [
        Text(
          number,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryBlue),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 13, color: textGrey),
        ),
      ],
    );
  }

  // --- Hàm hỗ trợ tạo lưới ảnh (GridView) ---
  Widget _buildPhotoGrid() {
    // Danh sách link ảnh nội thất mẫu
    final List<String> imageUrls = [
      'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?q=80&w=400&auto=format&fit=crop',
      'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?q=80&w=400&auto=format&fit=crop',
      'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?q=80&w=400&auto=format&fit=crop',
      'https://images.unsplash.com/photo-1593696140826-c58b021acf8b?q=80&w=400&auto=format&fit=crop',
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(), // Hiệu ứng nảy khi cuộn
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, // 3 cột
        crossAxisSpacing: 10, // Khoảng cách ngang
        mainAxisSpacing: 10, // Khoảng cách dọc
        childAspectRatio: 0.8, // Tỉ lệ khung hình (ép ảnh thành hình chữ nhật đứng giống thiết kế)
      ),
      itemCount: imageUrls.length,
      itemBuilder: (context, index) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            imageUrls[index],
            fit: BoxFit.cover,
          ),
        );
      },
    );
  }
}

// ==========================================
// CÔNG CỤ CẮT LƯỢN SÓNG (CustomClipper)
// ==========================================
class CurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 40); // Điểm bắt đầu bên trái (cách đáy 40px)

    // Vẽ đường cong lõm vào giữa
    var controlPoint = Offset(size.width / 2, size.height - 100);
    var endPoint = Offset(size.width, size.height - 40);

    path.quadraticBezierTo(controlPoint.dx, controlPoint.dy, endPoint.dx, endPoint.dy);
    path.lineTo(size.width, 0); // Vẽ lên góc trên phải
    path.close(); // Đóng đường vẽ
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
