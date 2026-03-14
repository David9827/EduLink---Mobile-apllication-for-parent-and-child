import 'package:edtech_app/features/books/pages/BooksTab.dart';
import 'package:flutter/material.dart';

import '../../schedule/pages/schedule_tab.dart';
import '../../chats/pages/chats_page.dart';
import '../../home/pages/home_tab.dart';
import '../../profile/pages/profile_tab.dart';


class MainLayout extends StatefulWidget {
  const MainLayout({super.key});
  static const String routeName = '/layout';
  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  // 1. Biến lưu vị trí tab hiện tại
  int _currentIndex = 0;

  // 2. Danh sách các màn hình (Lưu ý: Không dùng const ở đây nếu các màn hình có dữ liệu động)
  final List<Widget> _pages = [
    const HomeTab(),      // Tab 0
    const ChatsTab(),     // Tab 1
    const SchedulerTab(),// Tab 2
    const BooksTab(),  // Tab 3
    const ProfilesTab(),   // Tab 4

  ];

  // Hàm xử lý khi bấm đổi tab
  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 3. PHẦN THÂN: Dùng IndexedStack thay vì gọi trực tiếp _pages[_currentIndex]
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),

      // 4. THANH ĐIỀU HƯỚNG BÊN DƯỚI
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          type: BottomNavigationBarType.fixed, // Quan trọng: Giữ cho các icon không bị nhảy múa khi có > 3 tab
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF4894FE), // Màu xanh đang dùng ở tab Home
          unselectedItemColor: Colors.grey,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline),
              activeIcon: Icon(Icons.chat_bubble),
              label: 'Chats',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              activeIcon: Icon(Icons.calendar_month),
              label: 'Schedule',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.book),
              activeIcon: Icon(Icons.book),
              label: 'Books',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}



