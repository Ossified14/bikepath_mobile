import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

enum AppBadgeVariant {
  neutral,
  primary,
  pending,
  verified,
  rejected,
  easy,
  medium,
  hard,
}

class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.variant = AppBadgeVariant.neutral,
  });

  final String label;
  final AppBadgeVariant variant;

  static AppBadgeVariant fromDifficulty(String? difficulty) {
    switch (difficulty) {
      case 'easy':
        return AppBadgeVariant.easy;
      case 'medium':
        return AppBadgeVariant.medium;
      case 'hard':
        return AppBadgeVariant.hard;
      default:
        return AppBadgeVariant.neutral;
    }
  }

  static AppBadgeVariant fromReportStatus(String? status) {
    switch (status) {
      case 'pending':
        return AppBadgeVariant.pending;
      case 'verified':
        return AppBadgeVariant.verified;
      case 'rejected':
        return AppBadgeVariant.rejected;
      default:
        return AppBadgeVariant.neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (variant) {
      AppBadgeVariant.easy || AppBadgeVariant.verified => (
        AppColors.statusVerified.withValues(alpha: 0.12),
        AppColors.statusVerified,
      ),
      AppBadgeVariant.medium || AppBadgeVariant.pending => (
        AppColors.statusPending.withValues(alpha: 0.14),
        AppColors.statusPending,
      ),
      AppBadgeVariant.hard || AppBadgeVariant.rejected => (
        AppColors.statusRejected.withValues(alpha: 0.12),
        AppColors.statusRejected,
      ),
      AppBadgeVariant.primary => (
        AppColors.primary50,
        AppColors.primary700,
      ),
      AppBadgeVariant.neutral => (
        AppColors.neutral100,
        AppColors.neutral600,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
