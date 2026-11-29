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
/// Volunteer Dashboard — Figma redesign
/// All sign-out logic preserved from original.
/// -------------------------------------------------------

class VolunteerDashboardScreen extends StatefulWidget {
  const VolunteerDashboardScreen({super.key});

  @override
  State<VolunteerDashboardScreen> createState() =>
      _VolunteerDashboardScreenState();
}

class _VolunteerDashboardScreenState extends State<VolunteerDashboardScreen> {
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      final assistance = context.read<AssistanceProvider>();
      assistance.loadAvailableRequests();
      if (user != null) {
        assistance.loadActiveTasks(user.id);
        assistance.loadHistory(user.id);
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
      icon: Icons.task_alt_outlined,
      activeIcon: Icons.task_alt_rounded,
      label: 'My Tasks',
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
        context.push(AppRoutes.volunteerActiveTasks);
        break;
      case 2:
        context.push(AppRoutes.volunteerHistory);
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
    final firstName = user?.fullName.split(' ').first ?? 'Volunteer';
    final now = DateTime.now();
    final hour = now.hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    final available = assistance.availableRequests;
    final accepted = assistance.activeTasks;
    final completed =
        assistance.history.where((r) => r.status == 'completed').length;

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
                            GestureDetector(
                              onTap: () => _confirmSignOut(auth),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppTheme.lavenderSoft,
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
                                      color: AppTheme.lavenderInk,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // ── Impact banner ──
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF172B3A),
                                Color(0xFF204B50),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color:
                                      AppTheme.teal.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                    Icons.auto_awesome_rounded,
                                    color: Colors.white,
                                    size: 26),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'YOUR IMPACT',
                                      style: AppTheme.eyebrowStyle(
                                          color: AppTheme.teal),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'You\'ve helped $completed ${completed == 1 ? 'person' : 'people'}',
                                      style: AppTheme.display(
                                        size: 16,
                                        weight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Thank you for making a difference',
                                      style: AppTheme.body(
                                        size: 12,
                                        color: Colors.white
                                            .withValues(alpha: 0.7),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // ── Stats grid ──
                        Row(
                          children: [
                            _StatTile(
                              label: 'Available',
                              count: available.length,
                              color: AppTheme.teal,
                              bg: AppTheme.mint,
                              onTap: () => context
                                  .push(AppRoutes.volunteerAssistance),
                            ),
                            const SizedBox(width: 10),
                            _StatTile(
                              label: 'Accepted',
                              count: accepted.length,
                              color: AppTheme.blueInk,
                              bg: AppTheme.blueSoft,
                              onTap: () => context
                                  .push(AppRoutes.volunteerActiveTasks),
                            ),
                            const SizedBox(width: 10),
                            _StatTile(
                              label: 'Completed',
                              count: completed,
                              color: AppTheme.completedText,
                              bg: AppTheme.completedBg,
                              onTap: () =>
                                  context.push(AppRoutes.volunteerHistory),
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),

                        // ── Available requests ──
                        SectionHeader(
                          title: 'Available near you',
                          actionLabel: available.isNotEmpty ? 'See all' : null,
                          onAction: () =>
                              context.push(AppRoutes.volunteerAssistance),
                        ),
                        const SizedBox(height: 14),
                        if (available.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppTheme.line),
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.search_off_rounded,
                                    color: AppTheme.muted, size: 36),
                                const SizedBox(height: 8),
                                Text('No requests available right now',
                                    style: AppTheme.body(
                                        size: 14, color: AppTheme.muted)),
                              ],
                            ),
                          )
                        else
                          RequestCard(
                            request: available.first,
                            onTap: () =>
                                context.push(AppRoutes.volunteerAssistance),
                            trailing: GestureDetector(
                              onTap: () =>
                                  context.push(AppRoutes.volunteerAssistance),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppTheme.mint,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text('View',
                                    style: AppTheme.body(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color: AppTheme.teal,
                                    )),
                              ),
                            ),
                          ),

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
      '', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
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

class _StatTile extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _StatTile({
    required this.label,
    required this.count,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(
                '$count',
                style: AppTheme.display(
                    size: 24, weight: FontWeight.w800, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppTheme.body(
                    size: 11, weight: FontWeight.w600, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
