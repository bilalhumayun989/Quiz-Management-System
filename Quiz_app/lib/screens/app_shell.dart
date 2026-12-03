import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/quiz_api.dart';
import '../theme/app_theme.dart';
import 'explore_page.dart';
import 'home_page.dart';
import 'profile_page.dart';
import 'progress_page.dart';
import 'quiz_start_page.dart';
import 'welcome_page_content.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selectedTab = 0;
  bool signedIn = false;
  String? userId;
  String? userName;
  Map<String, dynamic>? dashboardStats;
  List<dynamic> history = [];
  Map<String, dynamic>? profile;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      userId = prefs.getString('userId');
      userName = prefs.getString('userName');
      signedIn = prefs.getString('token') != null && userId != null;
    });
    if (signedIn) _refreshUserData();
  }

  Future<void> _refreshUserData() async {
    final id = userId;
    if (!signedIn || id == null) return;
    try {
      final values = await Future.wait([
        QuizApi.get('/api/result/dashboard-stats/$id'),
        QuizApi.get('/api/result/results/$id'),
        QuizApi.get('/api/auth/profile'),
      ]);
      if (!mounted) return;
      setState(() {
        dashboardStats = Map<String, dynamic>.from(values[0] as Map);
        history = values[1] as List<dynamic>;
        profile = Map<String, dynamic>.from(values[2] as Map);
        userName = profile?['name']?.toString() ?? userName;
      });
    } catch (_) {
      // Keep the app usable if statistics are temporarily unavailable.
    }
}

  Future<void> _signedIn(Map<String, dynamic> user) async {
    if (!mounted) return;
    setState(() {
      signedIn = true;
      userId = user['_id']?.toString();
      userName = user['name']?.toString();
    });
    await _refreshUserData();
  }

  Future<void> _signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('userName');
    if (!mounted) return;
    setState(() {
      signedIn = false;
      userId = null;
      userName = null;
      dashboardStats = null;
      history = [];
      profile = null;
    });
  }

  void openTopic(String topic) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TopicPreviewPage(topic: topic, onQuizComplete: _refreshUserData),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (!signedIn) return WelcomePageScreen(onSignedIn: _signedIn);

    final pages = [
      HomePage(onExplore: () => setState(() => selectedTab = 1), onProgress: () => setState(() => selectedTab = 2), onTopic: openTopic, signedIn: true, userName: userName, stats: dashboardStats),
      TopicListPage(onTopic: openTopic),
      ProgressPage(signedIn: true, stats: dashboardStats, history: history, onRefresh: _refreshUserData),
      ProfilePage(signedIn: true, userName: userName, profile: profile, stats: dashboardStats, history: history, onProfileUpdated: _refreshUserData, onAuth: () {}, onSignOut: _signOut),
    ];

    return Scaffold(
      body: IndexedStack(index: selectedTab, children: pages),
      bottomNavigationBar: _CurvedBottomNavigation(
        selectedIndex: selectedTab,
        onSelected: (index) => setState(() => selectedTab = index),
      ),
    );
  }
}

class _CurvedBottomNavigation extends StatelessWidget {
  const _CurvedBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = [
    (icon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.explore_outlined, label: 'Explore'),
    (icon: Icons.bar_chart_rounded, label: 'Progress'),
    (icon: Icons.person_outline_rounded, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: SizedBox(
          height: 46,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  height: 35,
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111111),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Row(
                    children: List.generate(_items.length, (index) {
                      final item = _items[index];
                      final selected = index == selectedIndex;
                      return Expanded(
                        child: InkWell(
                          onTap: () => onSelected(index),
                          borderRadius: BorderRadius.circular(14),
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: selected ? 51 : 34,
                              height: 24,
                              decoration: BoxDecoration(
                                color: selected
                                    ? (index == 1
                                        ? const Color(0xFF83BFFF)
                                        : index == 2
                                            ? const Color(0xFFFF85A9)
                                            : index == 3
                                                ? const Color(0xFFC5A3FF)
                                                : const Color(0xFFFFD43B))
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(item.icon, size: 13, color: selected ? Colors.black : Colors.white),
                                  if (selected) ...[
                                    const SizedBox(width: 3),
                                    Text(item.label, style: const TextStyle(color: Colors.black, fontSize: 7, fontWeight: FontWeight.w800)),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
