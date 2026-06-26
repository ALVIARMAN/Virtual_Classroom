import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import '../../config/virtual_class_theme.dart';
import 'dashboard_screen.dart';
import 'classes_screen.dart';
import 'activity_screen.dart';
import 'profile_screen.dart';
import 'chat_screen.dart';
import '../../core/network/websocket_service.dart';
import '../../services/api_service.dart';
import '../auth/login_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  bool _isSidebarCollapsed = false;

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
            : CurvedNavigationBar(
                index: _currentIndex,
                height: 60,
                backgroundColor: Colors.transparent,
                color: theme.colorScheme.surface,
                buttonBackgroundColor: theme.colorScheme.primary,
                animationDuration: const Duration(milliseconds: 300),
                items: [
                  Icon(Icons.home, size: 30, color: _currentIndex == 0 ? Colors.white : theme.colorScheme.onSurfaceVariant),
                  Icon(Icons.class_, size: 30, color: _currentIndex == 1 ? Colors.white : theme.colorScheme.onSurfaceVariant),
                  Icon(Icons.notifications, size: 30, color: _currentIndex == 2 ? Colors.white : theme.colorScheme.onSurfaceVariant),
                  Icon(Icons.message, size: 30, color: _currentIndex == 3 ? Colors.white : theme.colorScheme.onSurfaceVariant),
                  Icon(Icons.person, size: 30, color: _currentIndex == 4 ? Colors.white : theme.colorScheme.onSurfaceVariant),
                ],
                onTap: _updateIndex,
              ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    await ApiService().logout();
    await WebSocketService.instance.disconnect();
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
    required this.onItemSelected,
    required this.navItems,
    required this.onLogout,
    required this.onCollapse,
  });

  final ThemeData theme;
  final int currentIndex;
  final ValueChanged<int> onItemSelected;
  final List<_NavItem> navItems;
  final VoidCallback onLogout;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      decoration: const BoxDecoration(
        gradient: VirtualClassTheme.primaryGradient,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
            child: Row(
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).colorScheme.primary.withOpacity(0.8),
                        Theme.of(context).colorScheme.primary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(3), // border thickness
                  child: ClipOval(
                    child: Image.network(
                      'https://media.licdn.com/dms/image/v2/D4D03AQEiXZGGIaZMEQ/profile-displayphoto-shrink_200_200/B4DZdeuu8HHMAg-/0/1749640999211?e=2147483647&v=beta&t=J4iNdNK6B0JWLmMrc4xSACEoqGHdAWESqv-P6wWyFEE',
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Icon(Icons.person, size: 40, color: Colors.white),
                        );
                      },
                    ),
                  ),
                ),


                const Spacer(),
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
