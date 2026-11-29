import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_theme.dart';
import '../../config/app_routes.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppTheme.paper,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 32),

                // ── Logo row ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.teal,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.shield_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'SmartHelp',
                      style: AppTheme.display(size: 22, weight: FontWeight.w800),
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                // ── Hero art ──
                _HeroArt(size: size),

                const SizedBox(height: 36),

                // ── Eyebrow ──
                Text(
                  'HELP IS CLOSER THAN EVER',
                  style: AppTheme.eyebrowStyle(),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 14),

                // ── Headline ──
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: AppTheme.display(
                        size: 30, weight: FontWeight.w800, height: 1.2),
                    children: [
                      const TextSpan(text: 'A helping hand,\n'),
                      TextSpan(
                        text: 'when it matters most.',
                        style: AppTheme.display(
                          size: 30,
                          weight: FontWeight.w800,
                          color: AppTheme.teal,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                Text(
                  'SmartHelp connects senior citizens with compassionate\nvolunteers for everyday assistance and peace of mind.',
                  style:
                      AppTheme.body(size: 15, color: AppTheme.muted, height: 1.5),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 36),

                // ── CTA button ──
                GestureDetector(
                  onTap: () => context.push(AppRoutes.roleSelection),
                  child: Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppTheme.teal,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppTheme.tealButtonShadow,
                    ),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Get started',
                            style: AppTheme.body(
                                size: 16,
                                weight: FontWeight.w700,
                                color: Colors.white),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded,
                              color: Colors.white, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // ── Fine print ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.shield_outlined,
                        size: 14, color: AppTheme.muted),
                    const SizedBox(width: 6),
                    Text(
                      'Free to use · Secure · Community-powered',
                      style: AppTheme.body(size: 12, color: AppTheme.muted),
                    ),
                  ],
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroArt extends StatelessWidget {
  final Size size;
  const _HeroArt({required this.size});

  @override
  Widget build(BuildContext context) {
    final diameter = size.width * 0.72;
    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer glow ring
          Container(
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppTheme.mint.withValues(alpha: 0.6),
                  AppTheme.paper,
                ],
                stops: const [0.6, 1.0],
              ),
            ),
          ),
          // Hero image (circular)
          ClipOval(
            child: Image.asset(
              'assets/images/smarthelp-hero.jpg',
              width: diameter * 0.78,
              height: diameter * 0.78,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: diameter * 0.78,
                height: diameter * 0.78,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.mint,
                ),
                child: const Icon(
                  Icons.people_rounded,
                  color: AppTheme.teal,
                  size: 72,
                ),
              ),
            ),
          ),
          // Trust pill
          Positioned(
            bottom: 12,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(100),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.teal,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Trusted community care',
                    style: AppTheme.body(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppTheme.ink),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
