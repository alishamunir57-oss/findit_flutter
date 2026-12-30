import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/explore_items_screen.dart';
import 'screens/report_item_screen.dart';
import 'screens/auth_gate.dart';
import 'screens/my_reports_screen.dart';
import 'screens/received_claims_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/my_claims_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/chat_inbox_screen.dart';
import 'services/firebase_service.dart';
import 'services/app_navigation_service.dart';

import 'services/supabase_service.dart';
import 'services/auth_service.dart';
import 'services/hive_service.dart';

import '../theme/app_theme.dart';

import 'widgets/animations.dart';
import 'widgets/mascot.dart';
import 'widgets/sky_background.dart';
import 'widgets/notification_bell.dart';
import 'widgets/chat_inbox_button.dart';

late ThemeController appThemeController;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive Local Database
  await HiveService.init();

  // Initialize Supabase Backend
  await SupabaseService.initialize();

  // Initialize Firebase Messaging
  await FirebaseService.initialize();

  // Initialize Theme Preferences
  appThemeController = await ThemeController.create();

  runApp(const FindItApp());
}

// =====================================================
// THEME CONTROLLER
// =====================================================

class ThemeController extends ChangeNotifier {
  bool isDarkMode = false;

  final SharedPreferences preferences;

  ThemeController._(this.preferences) {
    isDarkMode = preferences.getBool('isDarkMode') ?? false;
  }

  static Future<ThemeController> create() async {
    final preferences = await SharedPreferences.getInstance();
    return ThemeController._(preferences);
  }

  Future<void> toggleTheme() async {
    isDarkMode = !isDarkMode;
    notifyListeners();
    await preferences.setBool('isDarkMode', isDarkMode);
  }
}

// =====================================================
// MAIN APPLICATION
// =====================================================

class FindItApp extends StatelessWidget {
  const FindItApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appThemeController,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'FindIT',
          navigatorKey: AppNavigationService.navigatorKey,

          themeMode: appThemeController.isDarkMode
              ? ThemeMode.dark
              : ThemeMode.light,

          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),

          builder: (context, child) {
            return SkyBackground(child: child ?? const SizedBox.shrink());
          },

          home: const AuthGate(),
        );
      },
    );
  }
}

// =====================================================
// FINDIT HOME
// =====================================================

class FindItHome extends StatefulWidget {
  const FindItHome({super.key});

  @override
  State<FindItHome> createState() => _FindItHomeState();
}

class _FindItHomeState extends State<FindItHome> {
  int selectedIndex = 0;
  int _profileRevision = 0;

  final TextEditingController searchController = TextEditingController();

  static const Color primary = AppColors.blue;
  final List<String> titles = [
    'FindIT',
    'Explore Items',
    'My Reports',
    'Chats',
    'My Profile',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppNavigationService.setHomeReady(true);
      unawaited(_uploadPendingProfileImage());
    });
  }

  Future<void> _uploadPendingProfileImage() async {
    try {
      final uploaded =
          await AuthService.uploadPendingProfileImageForCurrentUser();
      if (!uploaded || !mounted) return;
      setState(() => _profileRevision++);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your saved profile picture was uploaded.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not upload your saved profile picture: $error'),
        ),
      );
    }
  }

  @override
  void dispose() {
    AppNavigationService.setHomeReady(false);
    searchController.dispose();
    super.dispose();
  }

  Future<void> _openReceivedClaims() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ReceivedClaimsScreen()),
    );
  }

  Future<void> _openMyClaims() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MyClaimsScreen()),
    );
  }

  Future<void> _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  Future<void> _logout() async {
    try {
      await AuthService.logout();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Logout failed: $e')));
    }
  }

  void openReportForm(String type) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReportItemScreen(itemType: type)),
    );
  }

  void _openExplore() {
    setState(() => selectedIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = appThemeController.isDarkMode;

    final List<Widget> pages = [
      buildHomePage(),
      const ExploreItemsScreen(embedded: true),
      const MyReportsScreen(),
      const ChatInboxScreen(embedded: true),
      ProfileScreen(key: ValueKey(_profileRevision)),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,

      // APP BAR
      appBar: AppBar(
        backgroundColor: context.isFindItDark
            ? context.findItSurface.withValues(alpha: 0.96)
            : Colors.white.withValues(alpha: 0.75),
        surfaceTintColor: Colors.transparent,

        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: Text(
            titles[selectedIndex],
            key: ValueKey(selectedIndex),
            style: TextStyle(
              color: context.findItText,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        actions: [
          IconButton(
            tooltip: 'Received Claims',
            onPressed: _openReceivedClaims,
            icon: Icon(
              Icons.fact_check_outlined,
              color: context.findItText,
            ),
          ),

          IconButton(
            tooltip: 'My Claims',
            onPressed: _openMyClaims,
            icon: Icon(
              Icons.assignment_turned_in_outlined,
              color: context.findItText,
            ),
          ),

          NotificationBell(onPressed: _openNotifications),

          IconButton(
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            onPressed: appThemeController.toggleTheme,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, animation) {
                return RotationTransition(
                  turns: animation,
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: Icon(
                isDark ? Icons.light_mode : Icons.dark_mode,
                key: ValueKey(isDark),
                color: context.findItText,
              ),
            ),
          ),

          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: Icon(Icons.logout, color: context.findItText),
          ),

          const SizedBox(width: 5),
        ],
      ),

      // KEEP EXISTING PAGES ALIVE
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: IndexedStack(
          key: ValueKey(selectedIndex),
          index: selectedIndex,
          children: pages,
        ),
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Reports',
          ),
          NavigationDestination(icon: ChatInboxBadgeIcon(), label: 'Chats'),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // ===================================================
  // HOME PAGE
  // ===================================================

  Widget buildHomePage() {
    return SingleChildScrollView(
      key: const ValueKey('homePage'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // WELCOME HERO
          FadeSlideIn(
            index: 0,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.findItSurface.withValues(
                  alpha: context.isFindItDark ? 0.96 : 0.86,
                ),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: context.findItBorder,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: context.isFindItDark ? 0.24 : 0.07,
                    ),
                    blurRadius: 20,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, Welcome! 👋',
                          style: TextStyle(
                            color: context.findItTextSoft,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'FindIT',
                          style: TextStyle(
                            color: context.findItText,
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Lost something? Found something? '
                          'Let us connect.',
                          style: TextStyle(
                            color: context.findItTextSoft,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  const FindItMascot(size: 100),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // SEARCH
          FadeSlideIn(
            index: 1,
            child: Container(
              decoration: BoxDecoration(
                color: context.findItSurface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: context.isFindItDark ? 0.2 : 0.06,
                    ),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: TextField(
                controller: searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _openExplore(),
                decoration: InputDecoration(
                  hintText: 'Search lost and found items...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: context.findItAccent,
                  ),
                  suffixIcon: IconButton(
                    onPressed: _openExplore,
                    icon: Icon(
                      Icons.arrow_forward_rounded,
                      color: context.findItAccent,
                    ),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 30),

          // ACTION SECTION
          FadeSlideIn(
            index: 2,
            child: Text(
              'What would you like to do?',
              style: TextStyle(
                color: context.findItText,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: PressScale(
                  child: actionButton(
                    title: 'I Lost',
                    subtitle: 'Find my item',
                    icon: Icons.search_rounded,
                    color: context.findItAccent,
                    onTap: () => openReportForm('lost'),
                  ),
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: PressScale(
                  child: actionButton(
                    title: 'I Found',
                    subtitle: 'Report an item',
                    icon: Icons.add_a_photo_outlined,
                    color: const Color(0xFF159B78),
                    onTap: () => openReportForm('found'),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 30),

          // EXPLORE SECTION
          FadeSlideIn(
            index: 3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Explore Items',
                  style: TextStyle(
                    color: context.findItText,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                TextButton(
                  onPressed: _openExplore,
                  child: const Text('View All'),
                ),
              ],
            ),
          ),

          PressScale(
            child: infoCard(
              Icons.explore_outlined,
              'Browse Lost & Found Items',
              'Explore reports submitted by other users.',
              onTap: _openExplore,
            ),
          ),

          PressScale(
            child: infoCard(
              Icons.assignment_outlined,
              'My Reports',
              'View and manage your submitted reports.',
              onTap: () => setState(() => selectedIndex = 2),
            ),
          ),

          PressScale(
            child: infoCard(
              Icons.notifications_active_outlined,
              'Notifications',
              'Stay updated about claims and possible matches.',
              onTap: _openNotifications,
            ),
          ),

          const SizedBox(height: 20),

          // HOW FINDIT WORKS
          FadeSlideIn(
            index: 4,
            child: Text(
              'How FindIT Works',
              style: TextStyle(
                color: context.findItText,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),

          const SizedBox(height: 15),

          infoCard(
            Icons.camera_alt_outlined,
            'Upload a photo',
            'Take a picture or select one from your gallery.',
          ),

          infoCard(
            Icons.auto_awesome,
            'Find possible matches',
            'FindIT suggests similar lost and found items.',
          ),

          infoCard(
            Icons.handshake_outlined,
            'Get your item back',
            'Connect with the finder and verify ownership.',
          ),

          const SizedBox(height: 15),
        ],
      ),
    );
  }

  // ===================================================
  // LOST / FOUND ACTION BUTTON
  // ===================================================

  Widget actionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Colors.white, size: 34),

              const SizedBox(height: 18),

              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 12),

              const Align(
                alignment: Alignment.centerRight,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===================================================
  // INFORMATION CARD
  // ===================================================

  Widget infoCard(
    IconData icon,
    String title,
    String description, {
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.findItSurface.withValues(
          alpha: context.isFindItDark ? 0.98 : 0.93,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.findItBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: context.isFindItDark ? 0.2 : 0.045,
            ),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  height: 49,
                  width: 49,
                  decoration: BoxDecoration(
                    color: context.findItSurfaceSoft,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(icon, color: context.findItAccent, size: 26),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: context.findItText,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        description,
                        style: TextStyle(
                          color: context.findItTextSoft,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                if (onTap != null)
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: context.findItAccent,
                    size: 15,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
