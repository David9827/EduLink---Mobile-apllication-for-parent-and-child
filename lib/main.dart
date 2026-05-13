import 'package:edulink/features/profile/pages/profile_tab.dart';
import 'package:edulink/features/profile/providers/profile_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/books/providers/books_provider.dart';
import 'features/books/providers/story_player_provider.dart';
import 'features/chats/providers/chats_provider.dart';
import 'core/services/app_config.dart';
import 'features/home/providers/robots_provider.dart';
import 'features/home/providers/children_provider.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  final authProvider = AuthProvider();
  await authProvider.restoreSession();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider(create: (_) => BooksProvider()),
        ChangeNotifierProvider(create: (_) => StoryPlayerProvider()),
        ChangeNotifierProvider(create: (_) => ChatsProvider()),
        ChangeNotifierProvider(create: (_) => ProfilesProvider()),
        ChangeNotifierProvider(create: (_) => RobotsProvider()),
        ChangeNotifierProvider(create: (_) => ChildrenProvider()),
      ],
      child: const App(),
    ),
  );
}
