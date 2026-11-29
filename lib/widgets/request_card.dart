import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/help_request_model.dart';
import 'status_badge.dart';
import 'category_icon_widget.dart';

class RequestCard extends StatelessWidget {
  final HelpRequestModel request;
  final VoidCallback? onTap;
  final Widget? trailing;

  const RequestCard({
    super.key,
    required this.request,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = _formatDate(request.createdAt);
    final isUrgent = request.urgency.toLowerCase() == 'immediate' ||
        request.urgency.toLowerCase() == 'high';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.line, width: 1),
          boxShadow: AppTheme.cardShadow,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: category icon + title + badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryIconWidget(category: request.category),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.category,
                        style: AppTheme.display(size: 14, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      StatusBadge(status: request.status),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            if (request.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                request.description,
                style: AppTheme.body(
                    size: 13, color: AppTheme.muted, height: 1.4),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 12),
            // Meta row
            Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                _MetaChip(
                  icon: Icons.calendar_today_rounded,
                  label: dateStr,
                ),
                _MetaChip(
                  icon: Icons.flag_rounded,
                  label: request.urgency,
                  color: isUrgent ? AppTheme.coral : AppTheme.muted,
                ),
                if (request.address != null)
                  _MetaChip(
                    icon: Icons.location_on_outlined,
                    label: request.address!,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${months[dt.month]} ${dt.year}';
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaChip({
    required this.icon,
    required this.label,
    this.color = AppTheme.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTheme.body(
              size: 11, color: color, weight: FontWeight.w500),
        ),
      ],
    );
  }
}
