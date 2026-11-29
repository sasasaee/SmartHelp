import 'package:flutter/material.dart';
import '../config/app_theme.dart';

/// Category icon widget — 44×44 tone-coloured rounded container.
/// Tones: grocery=mint, medicine=blue, essentials=sand, other=lavender
class CategoryIconWidget extends StatelessWidget {
  final String category;
  final double size;

  const CategoryIconWidget({
    super.key,
    required this.category,
    this.size = 44,
  });

  static _Tone _toneFor(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('grocery') || lower.contains('groceries')) {
      return _Tone(AppTheme.mint, AppTheme.teal, Icons.shopping_basket_outlined);
    } else if (lower.contains('medicine') || lower.contains('medical') || lower.contains('pharmacy')) {
      return _Tone(AppTheme.blueSoft, AppTheme.blueInk, Icons.medical_services_outlined);
    } else if (lower.contains('essential') || lower.contains('daily')) {
      return _Tone(AppTheme.sandSoft, AppTheme.sandInk, Icons.shopping_bag_outlined);
    } else if (lower.contains('transport') || lower.contains('travel')) {
      return _Tone(AppTheme.volunteerSoft, AppTheme.volunteerAccent, Icons.directions_car_outlined);
    } else {
      return _Tone(AppTheme.lavenderSoft, AppTheme.lavenderInk, Icons.auto_awesome_outlined);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tone = _toneFor(category);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone.bg,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(tone.icon, color: tone.fg, size: size * 0.5),
    );
  }
}

class _Tone {
  final Color bg;
  final Color fg;
  final IconData icon;
  const _Tone(this.bg, this.fg, this.icon);
}
