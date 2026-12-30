
import 'package:flutter/material.dart';

import 'explore_items_screen.dart';
import 'report_item_screen.dart';
import 'my_reports_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController searchController =
      TextEditingController();

  static const Color primaryColor = Color(0xFF3157D5);

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // OPEN SCREEN
  void openScreen(Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => screen,
      ),
    );
  }

  // REPORT LOST ITEM
  void reportLost() {
    openScreen(
      const ReportItemScreen(itemType: 'lost'),
    );
  }

  // REPORT FOUND ITEM
  void reportFound() {
    openScreen(
      const ReportItemScreen(itemType: 'found'),
    );
  }

  // OPEN EXPLORE
  void openExplore() {
    openScreen(const ExploreItemsScreen());
  }

  // OPEN NOTIFICATIONS
  void openNotifications() {
    openScreen(const NotificationsScreen());
  }

  // BOTTOM NAVIGATION
  void onNavigationSelected(int index) {
    switch (index) {
      case 0:
        break;

      case 1:
        openScreen(const ExploreItemsScreen());
        break;

      case 2:
        openScreen(const MyReportsScreen());
        break;

      case 3:
        openScreen(const ProfileScreen());
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.findItBackground,

      // APP BAR
      appBar: AppBar(
        backgroundColor: context.findItSurface,
        elevation: 0,

        title:         Text(
          'FindIT',
          style: TextStyle(
            color: context.findItAccent,
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: openNotifications,
            icon: Icon(
              Icons.notifications_outlined,
              color: context.findItText,
              size: 27,
            ),
          ),

          const SizedBox(width: 8),
        ],
      ),

      // HOME BODY
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            const SizedBox(height: 15),

            // WELCOME
            Text(
              'Welcome to FindIT! 👋',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: context.findItText,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Lost something? Found something?',
              style: TextStyle(
                fontSize: 15,
                color: context.findItTextSoft,
              ),
            ),

            const SizedBox(height: 25),

            // SEARCH
            TextField(
              controller: searchController,

              textInputAction: TextInputAction.search,

              onSubmitted: (_) {
                openExplore();
              },

              decoration: InputDecoration(
                hintText: 'Search items...',
                prefixIcon: const Icon(Icons.search),

                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: openExplore,
                ),

                filled: true,
                fillColor: context.findItSurface,

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 30),

            // ACTION SECTION
            Text(
              'What would you like to do?',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: context.findItText,
              ),
            ),

            const SizedBox(height: 18),

            // LOST AND FOUND BUTTONS
            Row(
              children: [
                Expanded(
                  child: _actionButton(
                    title: 'I Lost',
                    subtitle: 'Find my item',
                    icon: Icons.search,
                    color: primaryColor,
                    onTap: reportLost,
                  ),
                ),

                const SizedBox(width: 15),

                Expanded(
                  child: _actionButton(
                    title: 'I Found',
                    subtitle: 'Report an item',
                    icon: Icons.add_a_photo_outlined,
                    color: const Color(0xFF159B78),
                    onTap: reportFound,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // EXPLORE SECTION
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Explore Items',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: context.findItText,
                  ),
                ),

                TextButton(
                  onPressed: openExplore,
                  child: const Text(
                    'View All',
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 5),

            _infoCard(
              Icons.explore_outlined,
              'Browse Lost & Found Items',
              'Explore reports submitted by other users.',
              onTap: openExplore,
            ),

            _infoCard(
              Icons.assignment_outlined,
              'My Reports',
              'View and manage your submitted reports.',
              onTap: () {
                openScreen(const MyReportsScreen());
              },
            ),

            _infoCard(
              Icons.notifications_active_outlined,
              'Notifications',
              'Stay updated about claims and potential matches.',
              onTap: openNotifications,
            ),

            const SizedBox(height: 20),

            // HOW FINDIT WORKS
            Text(
              'How FindIT Works',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: context.findItText,
              ),
            ),

            const SizedBox(height: 15),

            _infoCard(
              Icons.camera_alt_outlined,
              'Upload a photo',
              'Take a picture or select one from your gallery.',
            ),

            _infoCard(
              Icons.auto_awesome,
              'Find possible matches',
              'FindIT suggests similar lost and found items.',
            ),

            _infoCard(
              Icons.handshake_outlined,
              'Get your item back',
              'Connect with the finder and verify ownership.',
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,

        onDestinationSelected: onNavigationSelected,

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),

          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            label: 'Explore',
          ),

          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            label: 'Reports',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // ACTION BUTTON WIDGET
  Widget _actionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),

      child: Container(
        padding: const EdgeInsets.all(18),

        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 32,
            ),

            const SizedBox(height: 18),

            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // INFORMATION CARD WIDGET
  Widget _infoCard(
    IconData icon,
    String title,
    String description, {
    VoidCallback? onTap,
  }) {
    return Card(
      elevation: 0,

      margin: const EdgeInsets.only(bottom: 12),

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),

      child: ListTile(
        onTap: onTap,

        leading: Icon(
          icon,
          color: primaryColor,
          size: 30,
        ),

        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        subtitle: Text(description),

        trailing: onTap == null
            ? null
            : Icon(
                Icons.arrow_forward_ios,
                size: 15,
                color: context.findItTextSoft,
              ),
      ),
    );
  }
}
