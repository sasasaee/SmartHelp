import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_routes.dart';
import '../../config/app_theme.dart';
import '../../widgets/custom_button.dart';

/// -------------------------------------------------------
/// Welcome Screen - Light background, catching buttons, clean navigation
/// -------------------------------------------------------

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: size.height * 0.05),

              // ── Top Brand Icon with Warm Glow ──
              Center(
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                    border: Border.all(
                      color: AppTheme.primaryColor.withValues(alpha: 0.5),
                      width: 2.5,
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.health_and_safety_rounded,
                      color: Color(0xFFD69E00),
                      size: 54,
                    ),
                  ),
                ),
              ),

              SizedBox(height: size.height * 0.04),

              // ── Welcome Headings ──
              const Text(
                'Welcome to',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textSecondary,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'SmartHelp',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.accentMauve.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Help is just a tap away',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF5A3E70),
                  ),
                ),
              ),

              const Spacer(),

              // ── Catching Action Buttons ──
              // Primary Large Eye-Catching Button
              CustomButton(
                text: 'Log In',
                onPressed: () => context.push(AppRoutes.login),
                icon: Icons.login_rounded,
                backgroundColor: AppTheme.primaryColor,
                textColor: AppTheme.buttonTextColor,
                height: 66,
              ),

              const SizedBox(height: 16),

              // Secondary Large Catching Button
              CustomButton(
                text: 'Create Account',
                onPressed: () => context.push(AppRoutes.register),
                icon: Icons.person_add_alt_1_rounded,
                backgroundColor: Colors.white,
                textColor: AppTheme.textPrimary,
                height: 64,
                isOutlined: true,
              ),

              SizedBox(height: size.height * 0.05),
            ],
          ),
        ),
      ),
    );
  }
}
