import 'package:flutter/material.dart';

import '../models/reading_entry.dart';
import '../theme/app_theme.dart';

/// Colored shelf status pill with high-contrast label.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.status,
    this.compact = false,
  });

  final ReadingStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.forStatus(status),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: compact ? 11.5 : 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.onStatus(status),
          height: 1.2,
        ),
      ),
    );
  }
}

/// Short rounded tab bar indicator (pink, yellow, or green).
class StatusTabBar extends StatelessWidget {
  const StatusTabBar({
    super.key,
    required this.status,
    this.width = 26,
    this.height = 6,
  });

  final ReadingStatus status;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.forStatus(status),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
    );
  }
}

/// Rounded square icon button (44x44 or 48x48) with 1px hairline border.
class HairlineIconButton extends StatelessWidget {
  const HairlineIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.showDot = false,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool showDot;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final button = Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.hairline, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 20, color: p.ink),
              if (showDot)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.tabPink,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Soft lilac pill chip for search history and book topics.
class SoftPillChip extends StatelessWidget {
  const SoftPillChip({
    super.key,
    required this.label,
    this.onTap,
    this.outlined = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: outlined ? p.surface : p.nilaSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.pill),
        side: outlined
            ? BorderSide(color: p.hairline, width: 1)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: p.ink,
            ),
          ),
        ),
      ),
    );
  }
}
