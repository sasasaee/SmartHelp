import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_theme.dart';
import '../../config/app_routes.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Back button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: GestureDetector(
                onTap: () => context.pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: const Icon(Icons.arrow_back_rounded,
                      color: AppTheme.ink, size: 20),
                ),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 28),

                    // Eyebrow
                    Text(
                      'WELCOME TO SMARTHELP',
                      style: AppTheme.eyebrowStyle(),
                    ),
                    const SizedBox(height: 10),

                    // Heading
                    Text(
                      'How would you like\nto use the app?',
                      style: AppTheme.display(
                          size: 26, weight: FontWeight.w800, height: 1.2),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Choose your role to get started. You can always change this later in settings.',
                      style: AppTheme.body(
                          size: 14, color: AppTheme.muted, height: 1.5),
                    ),

                    const SizedBox(height: 32),

                    // Senior Citizen card
                    _RoleCard(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE5F8F3), Color(0xFFF5FBF9)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderColor: const Color(0xFFCCEBE3),
                      tagColor: AppTheme.mint,
                      tagTextColor: AppTheme.teal,
                      tagLabel: 'I need a hand',
                      tagIcon: Icons.waving_hand_rounded,
                      icon: Icons.elderly_rounded,
                      iconColor: AppTheme.teal,
                      iconBg: AppTheme.mint,
                      title: 'Senior Citizen',
                      description:
                          'Get help with groceries, medicine pickups, daily errands, and more from trusted local volunteers.',
                      buttonLabel: 'Continue as Senior →',
                      onTap: () => context.push(
                        '${AppRoutes.login}?role=senior',
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Volunteer card
                    _RoleCard(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEEF1FB), Color(0xFFF8F6FC)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderColor: const Color(0xFFE0E3F0),
                      tagColor: AppTheme.lavenderSoft,
                      tagTextColor: AppTheme.lavenderInk,
                      tagLabel: 'I want to help',
                      tagIcon: Icons.volunteer_activism_rounded,
                      icon: Icons.groups_rounded,
                      iconColor: AppTheme.lavenderInk,
                      iconBg: AppTheme.lavenderSoft,
                      title: 'Volunteer',
                      description:
                          'Give back to your community by helping senior citizens with everyday tasks and essential services.',
                      buttonLabel: 'Continue as Volunteer →',
                      onTap: () => context.push(
                        '${AppRoutes.login}?role=volunteer',
                      ),
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final Gradient gradient;
  final Color borderColor;
  final Color tagColor;
  final Color tagTextColor;
  final String tagLabel;
  final IconData tagIcon;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String description;
  final String buttonLabel;
  final VoidCallback onTap;

  const _RoleCard({
    required this.gradient,
    required this.borderColor,
    required this.tagColor,
    required this.tagTextColor,
    required this.tagLabel,
    required this.tagIcon,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.description,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: borderColor, width: 1.4),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tag
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: tagColor,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(tagIcon, size: 13, color: tagTextColor),
                      const SizedBox(width: 5),
                      Text(
                        tagLabel,
                        style: AppTheme.body(
                            size: 11,
                            weight: FontWeight.w700,
                            color: tagTextColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Icon + text row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: iconColor, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTheme.display(
                            size: 18, weight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: AppTheme.body(
                            size: 13, color: AppTheme.muted, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Button
            Container(
              width: double.infinity,
              height: 46,
              decoration: BoxDecoration(
                color: iconColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  buttonLabel,
                  style: AppTheme.body(
                      size: 14, weight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
