import 'dart:async';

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
import '../purchases/purchase_service.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int selectedTab = 0;
  bool signedIn = false;
  bool isPremium = false;
  String? userId;
  String? userName;
  int? tokenBalance;
  Map<String, dynamic>? dashboardStats;
  List<dynamic> history = [];
  Map<String, dynamic>? profile;
  String? apiStatusMessage;
  Timer? _dailyRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PurchaseService.instance.initialize();
    PurchaseService.instance.addListener(_onPurchaseUpdate);
    _restoreSession();
  }

  @override
  void dispose() {
    _dailyRefreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    PurchaseService.instance.removeListener(_onPurchaseUpdate);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && signedIn) {
      _refreshUserData();
    }
  }

  void _scheduleDailyTokenRefresh() {
    _dailyRefreshTimer?.cancel();
    final now = DateTime.now().toUtc();
    final nextUtcDay = DateTime.utc(now.year, now.month, now.day + 1);
    _dailyRefreshTimer = Timer(nextUtcDay.difference(now), () async {
      if (!mounted || !signedIn) return;
      await _refreshUserData();
      if (mounted && signedIn) _scheduleDailyTokenRefresh();
    });
  }

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      userId = prefs.getString('userId');
      userName = prefs.getString('userName');
      signedIn = prefs.getString('token') != null && userId != null;
      isPremium = prefs.getBool('isPremium') ?? false;
      tokenBalance = prefs.getInt('tokenBalance') ?? (isPremium ? 125 : 50);
    });
    if (signedIn) {
      _refreshUserData();
      _scheduleDailyTokenRefresh();
    }
  }

  Future<void> _refreshUserData() async {
    final id = userId;
    if (!signedIn || id == null) return;
    var requestFailed = false;

    try {
      final profileData = Map<String, dynamic>.from(
        await QuizApi.get('/api/auth/profile') as Map,
      );
      await PurchaseService.instance.refreshPremiumStatus();
      final premiumStatus = PurchaseService.instance.isPremium;
      final refreshedBalance = int.tryParse(
        (profileData['tokenBalance'] ?? profileData['token_balance'])
                ?.toString() ??
            '',
      );
      if (!mounted) return;
      setState(() {
        profile = profileData;
        isPremium = premiumStatus ?? (profileData['isPremium'] == true);
        userName = profileData['name']?.toString() ?? userName;
        if (refreshedBalance != null) tokenBalance = refreshedBalance;
      });
      if (refreshedBalance != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('tokenBalance', refreshedBalance);
        await prefs.setBool('isPremium', isPremium);
      }
    } catch (_) {
      requestFailed = true;
    }

    try {
      final values = await Future.wait([
        QuizApi.get('/api/result/dashboard-stats/$id'),
        QuizApi.get('/api/result/results/$id'),
      ]);
      if (!mounted) return;
      setState(() {
        dashboardStats = Map<String, dynamic>.from(values[0] as Map);
        history = values[1] as List<dynamic>;
      });
    } catch (_) {
      requestFailed = true;
    }

    if (mounted) {
      setState(() {
        apiStatusMessage = requestFailed
            ? 'Could not refresh from the server. Showing saved information; check your connection and retry.'
            : null;
      });
    }
  }

  void _onPurchaseUpdate() {
    final premiumStatus = PurchaseService.instance.isPremium;
    if (premiumStatus == null || premiumStatus == isPremium) return;
    setState(() => isPremium = premiumStatus);
    unawaited(SharedPreferences.getInstance().then<void>((prefs) async {
      await prefs.setBool('isPremium', premiumStatus);
    }));
    if (signedIn) unawaited(_refreshUserData());
  }

  void _setTokenBalance(int balance) {
    if (mounted) setState(() => tokenBalance = balance);
    unawaited(SharedPreferences.getInstance().then<void>((prefs) async {
      await prefs.setInt('tokenBalance', balance);
    }));
  }

  Future<void> _signedIn(Map<String, dynamic> user) async {
    if (!mounted) return;
    setState(() {
      signedIn = true;
      userId = user['_id']?.toString();
      userName = user['name']?.toString();
      isPremium = user['isPremium'] == true;
      tokenBalance = int.tryParse(
        (user['tokenBalance'] ?? user['token_balance'])?.toString() ?? '',
      ) ?? tokenBalance ?? (isPremium ? 125 : 50);
    });
    await _refreshUserData();
    _scheduleDailyTokenRefresh();
    if (user['accountRestored'] == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your account deletion was canceled. Your account has been restored.')),
      );
    }
  }

  Future<void> _signOut() async {
    _dailyRefreshTimer?.cancel();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('userName');
    await prefs.remove('tokenBalance');
    await prefs.remove('isPremium');
    if (!mounted) return;
    setState(() {
      signedIn = false;
      userId = null;
      userName = null;
      tokenBalance = null;
      isPremium = false;
      dashboardStats = null;
      history = [];
      profile = null;
    });
  }

  Future<void> _deleteAccount() async {
    await QuizApi.post('/api/auth/delete-account', const {});
    await _signOut();
  }

  void openTopic(String topic) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TopicPreviewPage(
        topic: topic,
        userId: userId,
        tokenBalance: tokenBalance,
        onQuizComplete: _refreshUserData,
        onTokenBalanceChanged: _setTokenBalance,
        onTokenBalanceRefresh: _refreshUserData,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (!signedIn) return WelcomePageScreen(onSignedIn: _signedIn);

    final pages = [
      HomePage(onExplore: () => setState(() => selectedTab = 1), onProgress: () => setState(() => selectedTab = 2), onTopic: openTopic, signedIn: true, userName: userName, stats: dashboardStats, tokenBalance: tokenBalance, isPremium: isPremium),
      TopicListPage(onTopic: openTopic, tokenBalance: tokenBalance),
      ProgressPage(signedIn: true, stats: dashboardStats, history: history, onRefresh: _refreshUserData, tokenBalance: tokenBalance),
      ProfilePage(signedIn: true, isPremium: isPremium, userId: userId, userName: userName, profile: profile, stats: dashboardStats, history: history, onProfileUpdated: _refreshUserData, onAuth: () {}, onSignOut: _signOut, onDeleteAccount: _deleteAccount, onTokenBalanceChanged: _setTokenBalance, onTokenBalanceRefresh: _refreshUserData, tokenBalance: tokenBalance),
    ];

    return Scaffold(
      body: Column(
        children: [
          if (apiStatusMessage != null)
            MaterialBanner(
              backgroundColor: const Color(0xFFFFE8B2),
              content: Text(apiStatusMessage!),
              actions: [
                TextButton(
                  onPressed: _refreshUserData,
                  child: const Text('Retry'),
                ),
              ],
            ),
          Expanded(child: IndexedStack(index: selectedTab, children: pages)),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CurvedBottomNavigation(
            selectedIndex: selectedTab,
            onSelected: (index) => setState(() => selectedTab = index),
          ),
        ],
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
          height: 59,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 5, 8, 7),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111111),
                  borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: List.generate(_items.length, (index) {
                      final item = _items[index];
                      final selected = index == selectedIndex;
                      return Expanded(
                        child: InkWell(
                          onTap: () => onSelected(index),
                        borderRadius: BorderRadius.circular(18),
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: selected ? 91 : 40,
                              height: 34,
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
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(item.icon, size: 18, color: selected ? Colors.black : Colors.white),
                                  if (selected) ...[
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.w800),
                                      ),
                                    ),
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
