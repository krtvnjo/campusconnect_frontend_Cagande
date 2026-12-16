import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'announcements_screen.dart';
import 'events_screen.dart';
import 'schedule_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'student_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  int _unreadCount = 0;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
    _loadAdminRole();
  }

  Future<void> _loadAdminRole() async {
    final user = await AuthService().getCachedUser();
    if (!mounted) return;
    final isAdmin = user?['role'] == 'admin';
    setState(() {
      if (isAdmin && !_isAdmin && _currentIndex >= 4) {
        _currentIndex++;
      }
      _isAdmin = isAdmin;
    });
  }

  Future<void> _loadUnreadCount() async {
    try {
      final result = await ApiService().getNotifications();
      if (!mounted) return;
      setState(() => _unreadCount = result["unread_count"] as int);
    } catch (_) {
      // Silently fail: badge shows 0
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      const AnnouncementsScreen(),
      const EventsScreen(),
      const ScheduleScreen(),
      NotificationsScreen(
        onNotificationRead: () {
          setState(() => _unreadCount = (_unreadCount - 1).clamp(0, 999));
        },
      ),
      if (_isAdmin) const StudentListScreen(),
      const ProfileScreen(),
    ];

    final destinations = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.campaign_outlined),
        selectedIcon: Icon(Icons.campaign),
        label: 'Announcements',
      ),
      const NavigationDestination(
        icon: Icon(Icons.event_outlined),
        selectedIcon: Icon(Icons.event),
        label: 'Events',
      ),
      const NavigationDestination(
        icon: Icon(Icons.calendar_month_outlined),
        selectedIcon: Icon(Icons.calendar_month),
        label: 'Schedule',
      ),
      NavigationDestination(
        icon: Badge(
          isLabelVisible: _unreadCount > 0,
          label: Text("$_unreadCount"),
          child: const Icon(Icons.notifications_outlined),
        ),
        selectedIcon: Badge(
          isLabelVisible: _unreadCount > 0,
          label: Text("$_unreadCount"),
          child: const Icon(Icons.notifications),
        ),
        label: 'Notifications',
      ),
      if (_isAdmin)
        const NavigationDestination(
          icon: Icon(Icons.school_outlined),
          selectedIcon: Icon(Icons.school),
          label: 'Students',
        ),
      const NavigationDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person),
        label: 'Profile',
      ),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          setState(() => _currentIndex = idx);
          if (idx == 3) _loadUnreadCount();
        },
        destinations: destinations,
      ),
    );
  }
}
