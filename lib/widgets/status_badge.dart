import 'package:flutter/material.dart';
import '../config/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final lower = status.toLowerCase();

    Color bg;
    Color textColor;
    String label;
    IconData icon;

    switch (lower) {
      case 'pending':
        bg = AppTheme.pendingBg;
        textColor = AppTheme.pendingText;
        label = 'Pending';
        icon = Icons.schedule_rounded;
        break;
      case 'accepted':
      case 'in_progress':
        bg = AppTheme.acceptedBg;
        textColor = AppTheme.acceptedText;
        label = lower == 'in_progress' ? 'In Progress' : 'Accepted';
        icon = Icons.check_circle_outline_rounded;
        break;
      case 'completed':
        bg = AppTheme.completedBg;
        textColor = AppTheme.completedText;
        label = 'Completed';
        icon = Icons.verified_rounded;
        break;
      case 'cancelled':
      case 'canceled':
        bg = AppTheme.cancelledBg;
        textColor = AppTheme.cancelledText;
        label = 'Cancelled';
        icon = Icons.cancel_outlined;
        break;
      default:
        bg = AppTheme.segmentedBg;
        textColor = AppTheme.muted;
        label = status;
        icon = Icons.circle_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTheme.body(
              size: 11,
              weight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
