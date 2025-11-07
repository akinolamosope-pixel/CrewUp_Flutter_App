import 'package:flutter/material.dart';
import 'package:crew_up/screens/conversations_screen.dart';
import 'package:crew_up/screens/explore_screen.dart';
import 'package:crew_up/screens/profile_screen.dart';

class MainTabsScreen extends StatelessWidget {
  const MainTabsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('CrewUp'),
          actions: [
            IconButton(
              onPressed: () {
                // Navigate to the ProfileSettingsScreen
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (ctx) => const ProfileScreen(),
                  ),
                );
              },
              icon: const Icon(
                Icons.settings,
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.chat),
                text: 'Chats',
              ),
              Tab(
                icon: Icon(Icons.group),
                text: 'Discover',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            ConversationsScreen(),
            ExploreScreen(),
          ],
        ),
      ),
    );
  }
}