import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/pages/login_page.dart';
import 'features/books/pages/BooksTab.dart';
import 'features/chats/pages/chats_page.dart';
import 'features/navibar/pages/navibar.dart';
import 'features/profile/pages/edit_profile_page.dart';
import 'features/profile/pages/profile_tab.dart';
import 'features/schedule/pages/schedule_tab.dart';
import 'shared/themes/app_theme.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthGate(),
      routes: {
        LoginPage.routeName: (_) => const LoginPage(),
        MainLayout.routeName: (_) => const MainLayout(),
        ChatsTab.routeName: (_) => const ChatsTab(),
        SchedulerTab.routeName: (_) => const SchedulerTab(),
        BooksTab.routeName: (_) => const BooksTab(),
        ProfilesTab.routeName: (_) => const ProfilesTab(),
        EditProfilePage.routeName: (_) => const EditProfilePage(),
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (auth.isAuthenticated) {
      return const MainLayout();
    }

    return const LoginPage();
  }
}
