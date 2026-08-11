import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import '../../core/style/virtual_class_theme.dart';
import '../../models/user.dart';
import '../../widgets/header_gradient.dart';
import '../../widgets/virtual_class_avatar.dart';
import 'dashboard_screen.dart';
import '../classroom/classes_screen.dart';
import 'activity_screen.dart';
import 'profile_screen.dart';
import '../../features/chat/screens/chat_screen.dart';
import '../meeting/incoming_call_screen.dart';
import '../../core/navigation/navigation_service.dart';
import '../../core/network/websocket_service.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  bool _isSidebarCollapsed = false;
  User? _currentUser;
  final api = ApiService();
  bool _isShowingIncomingCall = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
    WebSocketService.instance.addEventListener('call_invite', _onCallInvite);
  }

  @override
  void dispose() {
    WebSocketService.instance.removeEventListener('call_invite', _onCallInvite);
    super.dispose();
  }

  void _onCallInvite(String event, Map<String, dynamic> payload) {
    if (!mounted) return;
    
    final callerId = payload['caller_id']?.toString();
    if (callerId != null && _currentUser != null && callerId == _currentUser!.id) {
      debugPrint("Ignoring call invite from self.");
      return;
    }

    if (_isShowingIncomingCall) {
      debugPrint("Already showing an incoming call screen, ignoring redundant invite.");
      return;
    }

    setState(() => _isShowingIncomingCall = true);
    NavigationService.instance.navigateTo(IncomingCallScreen(payload: payload)).then((_) {
      if (mounted) setState(() => _isShowingIncomingCall = false);
    });
  }

  Future<void> _loadUser() async {
    try {
      final data = await api.getMe();
      if (mounted) {
        setState(() => _currentUser = User.fromJson(data));
      }
    } catch (_) {}
  }

  final List<Widget> _screens = const [
    DashboardScreen(),
    ClassesScreen(),
    ActivityScreen(),
    ChatScreen(),
    ProfileScreen(),
  ];

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.grid_view, label: 'Dashboard', tabIndex: 0),
    _NavItem(icon: Icons.class_, label: 'Classes', tabIndex: 1),
    _NavItem(icon: Icons.notifications_none, label: 'Activity', tabIndex: 2),
    _NavItem(icon: Icons.message_outlined, label: 'Chat', tabIndex: 3),
    _NavItem(icon: Icons.person_outline, label: 'Profile', tabIndex: 4),
  ];

  void _updateIndex(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;
    final theme = Theme.of(context);

    final showSidebar = isWide && !_isSidebarCollapsed;

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        setState(() => _currentIndex = 0);
      },
      child: Scaffold(
        extendBody: true,
        body: Stack(
          children: [
            Row(
              children: [
                if (showSidebar)
                  _VirtualSidebar(
                    theme: theme,
                    currentIndex: _currentIndex,
                    currentUser: _currentUser,
                    onItemSelected: _updateIndex,
                    navItems: _navItems,
                    onLogout: () => _logout(context),
                    onCollapse: () {
                      setState(() => _isSidebarCollapsed = true);
                    },
                  ),
                Expanded(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: _screens,
                  ),
                ),
              ],
            ),
            if (isWide && _isSidebarCollapsed)
              Positioned(
                left: 12,
                top: 24,
                child: _SidebarToggleButton(
                  icon: Icons.arrow_forward_ios,
                  onTap: () => setState(() => _isSidebarCollapsed = false),
                  theme: theme,
                ),
              ),
          ],
        ),
        bottomNavigationBar: isWide
            ? null
            :CurvedNavigationBar(
          index: _currentIndex,
          height: 60,
          backgroundColor: Colors.transparent,

          // Material 3 surface color
          color: Colors.indigo,

          // Material 3 primary color
          buttonBackgroundColor: Colors.lightBlue,

          animationDuration: const Duration(milliseconds: 300),
          items: [
            Icon(
              Icons.home,
              size: 30,
              color: _currentIndex == 0
                  ? Colors.white
                  : Colors.lightBlueAccent,
            ),
            Icon(
              Icons.class_,
              size: 30,
              color: _currentIndex == 1
                  ? Colors.white
                  : Colors.lightBlueAccent,
            ),
            Icon(
              Icons.notifications,
              size: 30,
              color: _currentIndex == 2
                  ? Colors.white
                  : Colors.lightBlueAccent,
            ),
            Icon(
              Icons.message,
              size: 30,
              color: _currentIndex == 3
                  ? Colors.white
                  : Colors.lightBlueAccent,
            ),
            Icon(
              Icons.person,
              size: 30,
              color: _currentIndex == 4
                  ? Colors.white
                  : Colors.lightBlueAccent,
            ),
          ],
          onTap: _updateIndex,
        )
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    // Sign out from both Django and Supabase
    await AuthService().signOut();
    await ApiService().logout();
    
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}

class _VirtualSidebar extends StatelessWidget {
  const _VirtualSidebar({
    required this.theme,
    required this.currentIndex,
    this.currentUser,
    required this.onItemSelected,
    required this.navItems,
    required this.onLogout,
    required this.onCollapse,
  });

  final ThemeData theme;
  final int currentIndex;
  final User? currentUser;
  final ValueChanged<int> onItemSelected;
  final List<_NavItem> navItems;
  final VoidCallback onLogout;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      decoration: const BoxDecoration(
        gradient: VirtualClassTheme.headerGradient,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      VirtualClassAvatar(
                        name: currentUser?.fullName ?? 'User',
                        imageUrl: currentUser?.avatarUrl,
                        radius: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentUser?.fullName ?? 'User',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              currentUser?.email ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    onPressed: onCollapse,
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Navigation',
              style: theme.textTheme.titleSmall?.copyWith(
                color: Colors.white70,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: navItems.length,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemBuilder: (context, index) {
                final item = navItems[index];
                final selected = currentIndex == item.tabIndex;
                return _SidebarButton(
                  icon: item.icon,
                  label: item.label,
                  selected: selected,
                  onTap: () => onItemSelected(item.tabIndex),
                  backgroundColor: selected ? Colors.white : Colors.transparent,
                  foregroundColor:
                      selected ? const Color(0xFF0F1628) : Colors.white70,
                  outlineColor: selected
                      ? Colors.white
                      : Colors.white.withOpacity(0.1),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: Column(
              children: [
                _SidebarButton(
                  icon: Icons.account_circle_outlined,
                  label: 'Account',
                  selected: false,
                  onTap: () => onItemSelected(4),
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white70,
                  outlineColor: Colors.white.withOpacity(0.1),
                ),
                const SizedBox(height: 8),
                _SidebarButton(
                  icon: Icons.logout,
                  label: 'Logout',
                  selected: false,
                  onTap: onLogout,
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white70,
                  outlineColor: Colors.white.withOpacity(0.1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarToggleButton extends StatelessWidget {
  const _SidebarToggleButton({
    required this.icon,
    required this.onTap,
    required this.theme,
  });

  final IconData icon;
  final VoidCallback onTap;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: theme.colorScheme.surface,
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 16,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class _SidebarButton extends StatelessWidget {
  const _SidebarButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.outlineColor,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color outlineColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: outlineColor),
            ),
            child: Row(
              children: [
                Icon(icon, color: foregroundColor, size: 20),
                const SizedBox(width: 16),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: foregroundColor,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.tabIndex,
  });

  final IconData icon;
  final String label;
  final int tabIndex;
}
