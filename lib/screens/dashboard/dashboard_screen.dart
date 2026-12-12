import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_badge.dart';
import '../../widgets/app_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenRoutes,
    required this.onOpenReports,
    required this.onOpenPendingReports,
  });

  final VoidCallback onOpenRoutes;
  final VoidCallback onOpenReports;
  final VoidCallback onOpenPendingReports;

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;
    final isAdmin = user?.isAdmin ?? false;
    final isUser = user?.isUser ?? false;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat datang, ${user?.name ?? 'Pengguna'}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.neutral900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.email ?? 'Akun BikePath aktif',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.neutral600,
                      ),
                    ),
                  ],
                ),
              ),
              if (user != null)
                AppBadge(
                  label: 'Role: ${user.role}',
                  variant: isAdmin
                      ? AppBadgeVariant.primary
                      : AppBadgeVariant.neutral,
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (isUser) ...[
          _DashboardQuickCard(
            icon: Icons.alt_route,
            title: 'Rute Sepeda',
            description:
                'Lihat daftar rekaman jalur sepeda, jarak tempuh, dan informasi lintasan.',
            actionLabel: 'Buka Rute',
            onTap: onOpenRoutes,
          ),
          const SizedBox(height: 12),
        ],
        _DashboardQuickCard(
          icon: Icons.warning_amber_rounded,
          title: 'Laporan Jalur',
          description: isAdmin
              ? 'Pantau seluruh laporan kondisi jalur sepeda yang masuk.'
              : 'Pantau dan kirim laporan kondisi jalur sepeda terbaru.',
          actionLabel: 'Buka Laporan',
          onTap: onOpenReports,
        ),
        if (isAdmin) ...[
          const SizedBox(height: 12),
          _DashboardQuickCard(
            icon: Icons.verified_outlined,
            title: 'Verifikasi Laporan',
            description:
                'Tinjau dan verifikasi laporan yang masih menunggu persetujuan.',
            actionLabel: 'Verifikasi Sekarang',
            onTap: onOpenPendingReports,
          ),
        ],
      ],
    );
  }
}

class _DashboardQuickCard extends StatelessWidget {
  const _DashboardQuickCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.primary500, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.neutral900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.neutral600,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                actionLabel,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary500,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.arrow_forward,
                size: 15,
                color: AppColors.primary500,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
