import 'package:edtech_app/features/books/pages/BooksTab.dart';
import 'package:flutter/material.dart';

import '../../schedule/pages/schedule_tab.dart';
import '../../chats/pages/chats_page.dart';
import '../../home/pages/home_tab.dart';
import '../../profile/pages/profile_tab.dart';
import '../../books/widgets/mini_player_bar.dart';
import 'package:iconsax/iconsax.dart';
class MainLayout extends StatefulWidget {
  const MainLayout({super.key});
  static const String routeName = '/layout';
  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  static const Color _primaryBlue = Color(0xFF4894FE);
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomeTab(),
    const ChatsTab(),
    const SchedulerTab(),
    const BooksTab(),
    const ProfilesTab(),
  ];

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  Widget _buildActiveNavIcon(IconData iconData) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _primaryBlue.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(iconData, color: _primaryBlue),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: _pages),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: const MiniPlayerBar(),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEAF3FF), Colors.white],
          ),
          border: Border(top: BorderSide(color: Color(0xFFE2ECFA))),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: _primaryBlue,
          unselectedItemColor: const Color(0xFF8A94A6),
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
          showSelectedLabels: true,
          showUnselectedLabels: true,
          items: [
            BottomNavigationBarItem(
              icon: Icon(Iconsax.home_2),
              activeIcon: _buildActiveNavIcon(Iconsax.home_hashtag),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Iconsax.message),
              activeIcon: _buildActiveNavIcon(Iconsax.message_add),
              label: 'Chats',
            ),
            BottomNavigationBarItem(
              icon: Icon(Iconsax.calendar),
              activeIcon: _buildActiveNavIcon(Iconsax.calendar_add),
              label: 'Schedule',
            ),
            BottomNavigationBarItem(
              icon: Icon(Iconsax.book),
              activeIcon: _buildActiveNavIcon(Iconsax.book_saved),
              label: 'Books',
            ),
            BottomNavigationBarItem(
              icon: Icon(Iconsax.user),
              activeIcon: _buildActiveNavIcon(Iconsax.user_add),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
