import 'package:flutter/material.dart';
import '../config/app_theme.dart';

enum AppButtonVariant { primary, danger, ghost, outlineDanger }

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double? height;
  final bool isOutlined; // legacy alias → ghost
  final bool isDanger;
  final bool isGhost;
  final AppButtonVariant? variant;
  final Widget? icon;
  final double borderRadius;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.height,
    this.isOutlined = false,
    this.isDanger = false,
    this.isGhost = false,
    this.variant,
    this.icon,
    this.borderRadius = 16,
  });

  AppButtonVariant get _resolved {
    if (variant != null) return variant!;
    if (isDanger) return AppButtonVariant.danger;
    if (isGhost || isOutlined) return AppButtonVariant.ghost;
    return AppButtonVariant.primary;
  }

  @override
  Widget build(BuildContext context) {
    final v = _resolved;

    Color bg;
    Color fg;
    Color borderColor;
    List<BoxShadow> shadows;

    switch (v) {
      case AppButtonVariant.danger:
        bg = AppTheme.coral;
        fg = Colors.white;
        borderColor = Colors.transparent;
        shadows = AppTheme.coralButtonShadow;
        break;
      case AppButtonVariant.ghost:
        bg = Colors.white;
        fg = AppTheme.ink;
        borderColor = AppTheme.line;
        shadows = [];
        break;
      case AppButtonVariant.outlineDanger:
        bg = Colors.transparent;
        fg = AppTheme.coral;
        borderColor = AppTheme.coral;
        shadows = [];
        break;
      case AppButtonVariant.primary:
        bg = AppTheme.teal;
        fg = Colors.white;
        borderColor = Colors.transparent;
        shadows = AppTheme.tealButtonShadow;
    }

    final minH = height ?? 52.0;

    return GestureDetector(
      onTap: (isLoading || onPressed == null) ? null : onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: minH,
        decoration: BoxDecoration(
          color: (isLoading || onPressed == null)
              ? bg.withValues(alpha: 0.6)
              : bg,
          borderRadius: BorderRadius.circular(borderRadius),
          border: borderColor == Colors.transparent
              ? null
              : Border.all(color: borderColor, width: 1.4),
          boxShadow: shadows,
        ),
        child: Center(
          child: isLoading
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation<Color>(fg),
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      icon!,
                      const SizedBox(width: 8),
                    ],
                    Text(
                      text,
                      style: AppTheme.body(
                        size: 15,
                        weight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
