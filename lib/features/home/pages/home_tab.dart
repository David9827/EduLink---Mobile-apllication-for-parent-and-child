import 'package:flutter/material.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  // Khai báo các màu sắc chủ đạo dựa trên thiết kế
  final Color primaryBlue = const Color(0xFF4894FE);
  final Color textBlack = const Color(0xFF0D1B34);
  final Color textGrey = const Color(0xFF8696BB);
  final Color bgLightGrey = const Color(0xFFFAFAFA);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        // Dùng SingleChildScrollView để nội dung dài có thể cuộn được, chống tràn màn hình
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. PHẦN HEADER (Lời chào & Avatar)
              _buildHeader(),
              const SizedBox(height: 30),

              // 2. THẺ LỊCH HẸN BÁC SĨ (Màu xanh)
              _buildAppointmentCard(),
              const SizedBox(height: 25),

              // 3. THANH TÌM KIẾM
              _buildSearchBar(),
              const SizedBox(height: 25),

              // 4. DANH MỤC (Covid, Doctor, Medicine, Hospital)
              _buildCategories(),
              const SizedBox(height: 30),

              // 5. TIÊU ĐỀ "Near Doctor"
              Text(
                'List Robot',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textBlack,
                ),
              ),
              const SizedBox(height: 15),

              // 6. THẺ BÁC SĨ GẦN ĐÂY
              _buildNearDoctorCard(),

              const SizedBox(height: 20), // Khoảng trống dưới cùng
            ],
          ),
        ),
      ),
    );
  }

  // --- 1. WIDGET HEADER ---
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hello,',
              style: TextStyle(color: textGrey, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'Hi James',
              style: TextStyle(
                color: textBlack,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        // Chế cái mặt cười màu cam/xanh giống thiết kế
        Container(
          width: 50,
          height: 50,
          decoration: const BoxDecoration(
              color: Color(0xFF4894FE),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0xFFFFB272), // Viền bóng màu cam lệch sang trái
                  offset: Offset(-5, 0),
                )
              ]
          ),
          child: const Center(
            child: Icon(Icons.sentiment_satisfied_alt, color: Colors.white, size: 28),
          ),
        ),
      ],
    );
  }

  // --- 2. WIDGET THẺ LỊCH HẸN ---
  Widget _buildAppointmentCard() {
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
      child: Column(
        children: [
          // Nửa trên: Thông tin bác sĩ
          Row(
            children: [
              const CircleAvatar(
                radius: 25,
                backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=11'), // Ảnh mẫu anh da đen
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dr. Imran Syahir',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'General Robot',
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
            ],
          ),

          const SizedBox(height: 15),
          Divider(color: Colors.white.withOpacity(0.2), thickness: 1),
          const SizedBox(height: 15),

          // Nửa dưới: Thời gian
          Row(
            children: [
              const Icon(Icons.calendar_month_outlined, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              const Text('Sunday, 12 June', style: TextStyle(color: Colors.white, fontSize: 13)),
              const Spacer(),
              const Icon(Icons.access_time, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              const Text('11:00 - 12:00 AM', style: TextStyle(color: Colors.white, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }

  // --- 3. WIDGET THANH TÌM KIẾM ---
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

  // --- 4. WIDGET DANH MỤC ---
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

  // --- 5. WIDGET THẺ BÁC SĨ GẦN ĐÂY ---
  Widget _buildNearDoctorCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
              const CircleAvatar(
                radius: 25,
                backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=53'), // Ảnh mẫu bác sĩ nam
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dr. Joseph Brostito',
                      style: TextStyle(color: textBlack, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dental Specialist',
                      style: TextStyle(color: textGrey, fontSize: 14),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Icon(Icons.location_on_outlined, color: textGrey, size: 16),
                  const SizedBox(width: 4),
                  Text('1.2 KM', style: TextStyle(color: textGrey, fontSize: 13)),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),
          Divider(color: bgLightGrey, thickness: 1.5),
          const SizedBox(height: 20),

          Row(
            children: [
              const Icon(Icons.schedule, color: Color(0xFFFEB052), size: 18), // Màu cam
              const SizedBox(width: 8),
              const Text('4.8 (120 Reviews)', style: TextStyle(color: Color(0xFFFEB052), fontSize: 13)),
              const Spacer(),
              const Icon(Icons.schedule, color: Color(0xFF4894FE), size: 18), // Màu xanh
              const SizedBox(width: 8),
              const Text('Open at 17.00', style: TextStyle(color: Color(0xFF4894FE), fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }
}