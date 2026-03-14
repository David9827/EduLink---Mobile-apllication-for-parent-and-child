import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

class SchedulerTab extends StatefulWidget {
  const SchedulerTab({super.key});
  static const String routeName = "/schedule";
  @override
  State<SchedulerTab> createState() => _SchedulerTabState();
}

class _SchedulerTabState extends State<SchedulerTab> {
  // Biến lưu trữ ngày đang được focus và ngày đang được chọn
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay = DateTime.now();

  // Màu sắc chủ đạo
  final Color orangeColor = const Color(0xFFFF7A51);
  final Color greenColor = const Color(0xFF4FB987);
  final Color lightGreyBg = const Color(0xFFF6F7F9);
  final Color textGrey = const Color(0xFF9E9E9E);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // 1. HEADER (Thay đổi động theo ngày được chọn)
              _buildHeader(),
              const SizedBox(height: 20),

              // 2. THANH LỊCH THẬT SỰ (Table Calendar)
              _buildRealCalendar(),
              const SizedBox(height: 25),

              // 3. TIÊU ĐỀ DANH SÁCH
              _buildListHeader(),
              const SizedBox(height: 15),

              // 4. TIMELINE (Danh sách lịch học)
              Expanded(
                child: ListView(

                  children: [
                    _buildTimelineItem(
                      startTime: '11:35', endTime: '13:05',
                      title: 'Mathematics', chapter: 'Chapter 1: Introduction',
                      room: 'Room 6-205', teacher: 'Brooklyn Williamson',
                      isActive: true, teacherAvatar: 'https://i.pravatar.cc/150?img=68',
                    ),
                    _buildTimelineItem(
                      startTime: '13:15', endTime: '14:45',
                      title: 'Biology', chapter: 'Chapter 3: Animal Kingdom',
                      room: 'Room 2-168', teacher: 'Julie Watson',
                      isActive: false, teacherAvatar: 'https://i.pravatar.cc/150?img=47',
                    ),
                    _buildTimelineItem(
                      startTime: '15:10', endTime: '16:40',
                      title: 'Geography', chapter: 'Chapter 2: Economy USA',
                      room: 'Room 1-403', teacher: 'Jenny Alexander',
                      isActive: false, teacherAvatar: 'https://i.pravatar.cc/150?img=12',
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGET HEADER ĐỘNG ---
  Widget _buildHeader() {
    // Dùng thư viện intl để format ngày đang chọn
    final dayNumber = DateFormat('d').format(_selectedDay ?? _focusedDay); // VD: 24
    final dayName = DateFormat('EEE').format(_selectedDay ?? _focusedDay);  // VD: Wed
    final monthYear = DateFormat('MMM yyyy').format(_selectedDay ?? _focusedDay); // VD: Jan 2026

    return Row(
      children: [
        Text(
          dayNumber,
          style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, height: 1.0),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dayName,
              style: const TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w600),
            ),
            Text(
              monthYear,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
            ),
          ],
        ),
        const Spacer(),

        // Nút Today (Bấm vào để quay về hôm nay)
        GestureDetector(
          onTap: () {
            setState(() {
              _selectedDay = DateTime.now();
              _focusedDay = DateTime.now();
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: greenColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Today',
              style: TextStyle(color: greenColor, fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }

  // --- WIDGET LỊCH (TABLE CALENDAR) ---
  Widget _buildRealCalendar() {
    return TableCalendar(
      firstDay: DateTime.utc(2020, 1, 1),
      lastDay: DateTime.utc(2030, 12, 31),
      focusedDay: _focusedDay,
      rowHeight: 85,
      calendarFormat: CalendarFormat.week, // Chỉ hiển thị 1 tuần theo chiều ngang
      startingDayOfWeek: StartingDayOfWeek.sunday, // Chủ nhật đứng đầu
      headerVisible: false, // Ẩn cái header mặc định của thư viện đi
      daysOfWeekVisible: false, // Ẩn hàng tên ngày mặc định để tự custom gộp vào 1 cục

      // Xử lý sự kiện khi bấm vào ngày
      selectedDayPredicate: (day) {
        return isSameDay(_selectedDay, day);
      },
      onDaySelected: (selectedDay, focusedDay) {
        if (!isSameDay(_selectedDay, selectedDay)) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay; // Để lịch không bị nhảy về tuần cũ
          });
        }
      },

      // Custom giao diện từng ngày cho giống 100% thiết kế của bạn
      calendarBuilders: CalendarBuilders(
        defaultBuilder: (context, day, focusedDay) => _buildCalendarDay(day, isSelected: false),
        selectedBuilder: (context, day, focusedDay) => _buildCalendarDay(day, isSelected: true),
        todayBuilder: (context, day, focusedDay) => _buildCalendarDay(day, isSelected: isSameDay(_selectedDay, day)),
        outsideBuilder: (context, day, focusedDay) => _buildCalendarDay(day, isSelected: false, isOutside: true),
      ),
    );
  }

  // Khối giao diện cho 1 ngày cụ thể trong thanh lịch
  Widget _buildCalendarDay(DateTime day, {required bool isSelected, bool isOutside = false}) {
    // Lấy chữ cái đầu tiên của thứ (S, M, T, W...)
    String dayOfWeek = DateFormat('E').format(day).substring(0, 1);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4), // Khoảng cách giữa các ngày
      padding: const EdgeInsets.symmetric(vertical: 10),
      width: double.infinity,
      decoration: BoxDecoration(
        color: isSelected ? orangeColor : Colors.transparent, // Bấm vào đổi màu cam
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            dayOfWeek,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey.shade400,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${day.day}', // Số ngày
            style: TextStyle(
              color: isSelected ? Colors.white : (isOutside ? Colors.grey.shade300 : Colors.black87),
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET TIÊU ĐỀ TIME & COURSE ---
  Widget _buildListHeader() {
    return Row(
      children: [
        SizedBox(width: 55, child: Text('Time', style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.w600))),
        const SizedBox(width: 25),
        Text('Course', style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.w600)),
        const Spacer(),
        Icon(Icons.sort, color: Colors.grey.shade400),
      ],
    );
  }

  // --- WIDGET TỪNG DÒNG LỊCH HỌC ---
  Widget _buildTimelineItem({required String startTime, required String endTime, required String title, required String chapter, required String room, required String teacher, required bool isActive, required String teacherAvatar}) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 55,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 15),
                Text(startTime, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 4),
                Text(endTime, style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
              ],
            ),
          ),
          VerticalDivider(color: Colors.grey.shade200, thickness: 1.5, width: 25),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 15.0),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isActive ? greenColor : lightGreyBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(title, style: TextStyle(color: isActive ? Colors.white : Colors.black87, fontSize: 18, fontWeight: FontWeight.bold)),
                        Icon(Icons.more_vert, color: isActive ? Colors.white : Colors.grey.shade500, size: 20),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(chapter, style: TextStyle(color: isActive ? Colors.white.withOpacity(0.9) : Colors.black87, fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined, color: isActive ? Colors.white : textGrey, size: 16),
                        const SizedBox(width: 6),
                        Text(room, style: TextStyle(color: isActive ? Colors.white : textGrey, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        CircleAvatar(radius: 10, backgroundImage: NetworkImage(teacherAvatar)),
                        const SizedBox(width: 6),
                        Text(teacher, style: TextStyle(color: isActive ? Colors.white : textGrey, fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
