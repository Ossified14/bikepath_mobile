import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

enum AppAlertType { error, success, warning, info }

class AppAlert extends StatelessWidget {
  const AppAlert({
    super.key,
    required this.message,
    this.type = AppAlertType.error,
  });

  final String message;
  final AppAlertType type;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (type) {
      AppAlertType.error => AppColors.statusRejected,
      AppAlertType.success => AppColors.statusVerified,
      AppAlertType.warning => AppColors.statusPending,
      AppAlertType.info => AppColors.primary600,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        message,
        style: TextStyle(fontSize: 13, color: color, height: 1.4),
      ),
    );
  }
}
