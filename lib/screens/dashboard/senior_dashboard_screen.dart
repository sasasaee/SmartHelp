import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_routes.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/assistance_provider.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/request_card.dart';
import '../../widgets/section_header.dart';

/// -------------------------------------------------------
/// Senior Dashboard — Figma redesign
/// All sign-out logic preserved from original.
/// -------------------------------------------------------

class SeniorDashboardScreen extends StatefulWidget {
  const SeniorDashboardScreen({super.key});

  @override
  State<SeniorDashboardScreen> createState() => _SeniorDashboardScreenState();
}

class _SeniorDashboardScreenState extends State<SeniorDashboardScreen> {
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        context.read<AssistanceProvider>().loadSeniorRequests(user.id);
      }
    });
  }

  static const _navItems = [
    AppNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    AppNavItem(
      icon: Icons.list_alt_outlined,
      activeIcon: Icons.list_alt_rounded,
      label: 'Requests',
    ),
    AppNavItem(
      icon: Icons.history_outlined,
      activeIcon: Icons.history_rounded,
      label: 'History',
    ),
    AppNavItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  void _onNavTap(int i) {
    switch (i) {
      case 0:
        setState(() => _navIndex = 0);
        break;
      case 1:
        context.push(AppRoutes.seniorAssistance);
        break;
      case 2:
        context.push(AppRoutes.seniorAssistance);
        break;
      case 3:
        _showProfile();
        break;
    }
  }

  Future<void> _confirmSignOut(AuthProvider auth) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Sign Out', style: AppTheme.display(size: 18)),
        content: Text('Are you sure you want to sign out?',
            style: AppTheme.body(size: 15)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.coral,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await auth.signOut();
      if (mounted) context.go(AppRoutes.welcome);
    }
  }

  void _showProfile() {
    final auth = context.read<AuthProvider>();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Logged in as ${auth.user?.fullName ?? 'You'}'),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final assistance = context.watch<AssistanceProvider>();
    final user = auth.user;
    final firstName = user?.fullName.split(' ').first ?? 'Friend';
    final now = DateTime.now();
    final hour = now.hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    // Active requests (pending/accepted)
    final active = assistance.seniorRequests
        .where((r) => r.status == 'pending' || r.status == 'accepted')
        .toList();

    return Scaffold(
      backgroundColor: AppTheme.paper,
      body: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Top bar ──
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_weekday(now.weekday)}, ${_month(now.month)} ${now.day}',
                                    style: AppTheme.eyebrowStyle(),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$greeting, $firstName!',
                                    style: AppTheme.display(
                                        size: 22, weight: FontWeight.w800),
                                  ),
                                ],
                              ),
                            ),
                            // Avatar
                            GestureDetector(
                              onTap: () => _confirmSignOut(auth),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppTheme.mint,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: AppTheme.line, width: 2),
                                ),
                                child: Center(
                                  child: Text(
                                    _initials(firstName),
                                    style: AppTheme.body(
                                      size: 16,
                                      weight: FontWeight.w700,
                                      color: AppTheme.teal,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // ── SOS Banner ──
                        GestureDetector(
                          onTap: () =>
                              context.push(AppRoutes.emergencySos),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFD64D4D),
                                  Color(0xFFF06464),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: AppTheme.coralButtonShadow,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'EMERGENCY',
                                        style: AppTheme.eyebrowStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.8)),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'SOS',
                                        style: AppTheme.display(
                                          size: 32,
                                          weight: FontWeight.w900,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Tap to view emergency plan',
                                        style: AppTheme.body(
                                          size: 13,
                                          color: Colors.white
                                              .withValues(alpha: 0.85),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color:
                                        Colors.white.withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.sos_rounded,
                                    color: Colors.white,
                                    size: 36,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ── How can we help? ──
                        Text(
                          'How can we help?',
                          style: AppTheme.display(
                              size: 17, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 14),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.5,
                          children: [
                            _CategoryTile(
                              label: 'Grocery\nShopping',
                              bg: AppTheme.mint,
                              fg: AppTheme.teal,
                              icon: Icons.shopping_basket_outlined,
                              onTap: () =>
                                  context.push(AppRoutes.seniorAssistance),
                            ),
                            _CategoryTile(
                              label: 'Medicine\nPickup',
                              bg: AppTheme.blueSoft,
                              fg: AppTheme.blueInk,
                              icon: Icons.medical_services_outlined,
                              onTap: () =>
                                  context.push(AppRoutes.seniorAssistance),
                            ),
                            _CategoryTile(
                              label: 'Daily\nEssentials',
                              bg: AppTheme.sandSoft,
                              fg: AppTheme.sandInk,
                              icon: Icons.shopping_bag_outlined,
                              onTap: () =>
                                  context.push(AppRoutes.seniorAssistance),
                            ),
                            _CategoryTile(
                              label: 'Other\nAssistance',
                              bg: AppTheme.lavenderSoft,
                              fg: AppTheme.lavenderInk,
                              icon: Icons.auto_awesome_outlined,
                              onTap: () =>
                                  context.push(AppRoutes.seniorAssistance),
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),

                        // ── Active requests ──
                        SectionHeader(
                          title: 'My active requests',
                          actionLabel: active.isNotEmpty ? 'See all' : null,
                          onAction: () =>
                              context.push(AppRoutes.seniorAssistance),
                        ),
                        const SizedBox(height: 14),
                        if (active.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border:
                                  Border.all(color: AppTheme.line),
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.inbox_outlined,
                                    color: AppTheme.muted, size: 36),
                                const SizedBox(height: 8),
                                Text('No active requests',
                                    style: AppTheme.body(
                                        size: 14,
                                        color: AppTheme.muted)),
                              ],
                            ),
                          )
                        else
                          RequestCard(
                            request: active.first,
                            onTap: () =>
                                context.push(AppRoutes.seniorAssistance),
                          ),

                        // Bottom padding for nav bar
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // ── Floating bottom nav ──
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AppBottomNavBar(
                currentIndex: _navIndex,
                onTap: _onNavTap,
                items: _navItems,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _weekday(int d) {
    const days = [
      '', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday',
      'Saturday', 'Sunday'
    ];
    return days[d];
  }

  String _month(int m) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[m];
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}

class _CategoryTile extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final IconData icon;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.label,
    required this.bg,
    required this.fg,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: fg, size: 26),
            Text(
              label,
              style: AppTheme.body(
                  size: 13, weight: FontWeight.w700, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}
