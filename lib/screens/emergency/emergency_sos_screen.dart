import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_theme.dart';
import '../../widgets/custom_button.dart';

/// -------------------------------------------------------
/// Emergency SOS Screen - Clear, large buttons, simple navigation
/// -------------------------------------------------------

class EmergencySosScreen extends StatelessWidget {
  const EmergencySosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Emergency SOS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          tooltip: 'Back',
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              // Giant Catching SOS Button with pulsing glowing rings
              GestureDetector(
                onTap: () => _triggerSos(context),
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.emergencyColor,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.emergencyColor.withValues(alpha: 0.4),
                        blurRadius: 30,
                        spreadRadius: 8,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.sos_rounded, size: 72, color: Colors.white),
                        SizedBox(height: 4),
                        Text(
                          'PRESS FOR HELP',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              const Text(
                'Emergency Assistance',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Pressing the red button instantly alerts your registered emergency contacts and nearby verified volunteers with your exact location.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
              ),

              const Spacer(),

              // Large Back / Cancel Button for straightforward navigation
              CustomButton(
                text: 'Back to Safety',
                onPressed: () => context.pop(),
                backgroundColor: Colors.white,
                textColor: AppTheme.textPrimary,
                icon: Icons.arrow_back_rounded,
                isOutlined: true,
                height: 60,
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _triggerSos(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Icon(
              Icons.warning_amber_rounded,
              color: AppTheme.emergencyColor,
              size: 32,
            ),
            SizedBox(width: 10),
            Text('SOS Alert Sent!'),
          ],
        ),
        content: const Text(
          'Your emergency signal has been broadcast. Help is being notified immediately.',
          style: TextStyle(fontSize: 17, height: 1.4),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.emergencyColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'OK',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
