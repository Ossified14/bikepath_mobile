import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/bike_route.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/app_alert.dart';
import '../../widgets/app_badge.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';

class RouteDetailScreen extends StatefulWidget {
  const RouteDetailScreen({super.key, required this.routeId});

  final int routeId;

  @override
  State<RouteDetailScreen> createState() => _RouteDetailScreenState();
}

class _RouteDetailScreenState extends State<RouteDetailScreen> {
  BikeRoute? _route;
  bool _loading = true;
  String? _error;

  bool _togglingPublish = false;
  String? _actionError;
  bool _modified = false;

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  Future<void> _loadRoute() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await ApiClient.get('/routes/${widget.routeId}');
      final data = res is Map<String, dynamic>
          ? (res['data'] ?? res['route'] ?? res)
          : null;
      if (data is! Map<String, dynamic>) {
        throw ApiException(message: 'Data tidak ditemukan', statusCode: 404);
      }
      if (!mounted) return;
      setState(() {
        _route = BikeRoute.fromJson(data);
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = ApiClient.formatErrorMessage(
          err,
          fallback: 'Gagal memuat detail rute.',
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _togglePublish() async {
    final route = _route;
    if (route == null) return;

    setState(() {
      _togglingPublish = true;
      _actionError = null;
    });

    try {
      final res = await ApiClient.patch(
        '/routes/${route.id}/publish',
        body: {'is_published': !route.isPublished},
      );
      final updatedMap = res is Map<String, dynamic>
          ? (res['data'] ?? res['route'] ?? res)
          : null;
      final nextPublished = updatedMap is Map<String, dynamic> &&
              updatedMap['is_published'] != null
          ? (updatedMap['is_published'] == true ||
              updatedMap['is_published'] == 1)
          : !route.isPublished;

      if (!mounted) return;
      setState(() {
        _route = route.copyWith(isPublished: nextPublished);
        _modified = true;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _actionError = ApiClient.formatErrorMessage(
          err,
          fallback: 'Gagal mengubah status publikasi rute.',
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _togglingPublish = false;
        });
      }
    }
  }

  Future<void> _confirmDelete() async {
    final route = _route;
    if (route == null) return;

    final deleted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _DeleteRouteDialog(
        routeId: route.id,
        routeName: route.name,
      ),
    );

    if (deleted == true && mounted) {
      Navigator.of(context).pop('deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;
    final route = _route;
    final isOwner = user != null &&
        route != null &&
        route.createdById != null &&
        user.id == route.createdById;
    final canDelete =
        user != null && route != null && (isOwner || user.isAdmin);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_modified ? _route : null);
      },
      child: Scaffold(
        backgroundColor: AppColors.neutral50,
        appBar: AppBar(
          title: const Text('Detail Rute'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null || route == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: AppCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error ?? 'Data tidak ditemukan',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.statusRejected,
                              ),
                            ),
                            const SizedBox(height: 14),
                            AppButton(
                              label: 'Kembali',
                              variant: AppButtonVariant.secondary,
                              onPressed: () => Navigator.of(context).pop(),
                              compact: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      AppCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              route.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral900,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                AppBadge(
                                  label: getDifficultyLabel(route.difficulty),
                                  variant: AppBadge.fromDifficulty(
                                    route.difficulty,
                                  ),
                                ),
                                if (isOwner)
                                  AppBadge(
                                    label:
                                        route.isPublished ? 'Publik' : 'Privat',
                                    variant: route.isPublished
                                        ? AppBadgeVariant.verified
                                        : AppBadgeVariant.neutral,
                                  ),
                              ],
                            ),
                            if (isOwner || canDelete) ...[
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  if (isOwner)
                                    AppButton(
                                      label: _togglingPublish
                                          ? 'Memproses...'
                                          : (route.isPublished
                                              ? 'Jadikan Privat'
                                              : 'Publikasikan'),
                                      variant: route.isPublished
                                          ? AppButtonVariant.secondary
                                          : AppButtonVariant.primary,
                                      loading: _togglingPublish,
                                      onPressed: _togglePublish,
                                      compact: true,
                                    ),
                                  if (canDelete)
                                    AppButton(
                                      label: 'Hapus',
                                      variant: AppButtonVariant.secondary,
                                      onPressed: _confirmDelete,
                                      compact: true,
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_actionError != null) ...[
                        const SizedBox(height: 12),
                        AppAlert(
                          message: _actionError!,
                          type: AppAlertType.error,
                        ),
                      ],
                      const SizedBox(height: 14),
                      AppCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Deskripsi Rute',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              (route.description != null &&
                                      route.description!.trim().isNotEmpty)
                                  ? route.description!
                                  : 'Tidak ada deskripsi untuk rute ini.',
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.neutral600,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      AppCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Informasi Rute',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral900,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _InfoRow(
                              label: 'Tingkat Kesulitan',
                              valueWidget: AppBadge(
                                label: getDifficultyLabel(route.difficulty),
                                variant: AppBadge.fromDifficulty(
                                  route.difficulty,
                                ),
                              ),
                            ),
                            const Divider(),
                            _InfoRow(
                              label: 'Jarak Tempuh',
                              value: formatDistanceKm(route.distance),
                            ),
                            const Divider(),
                            _InfoRow(
                              label: 'Titik Koordinat',
                              value: '${route.pointCount} titik',
                            ),
                            const Divider(),
                            _InfoRow(
                              label: 'Dibuat oleh',
                              value: route.creatorName ?? 'Pengguna',
                            ),
                            if (route.createdAt != null) ...[
                              const Divider(),
                              _InfoRow(
                                label: 'Tanggal Dibuat',
                                value: formatDateId(route.createdAt),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    this.value,
    this.valueWidget,
  });

  final String label;
  final String? value;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.neutral600),
          ),
          const SizedBox(width: 12),
          if (valueWidget != null)
            valueWidget!
          else
            Flexible(
              child: Text(
                value ?? '-',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.neutral900,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DeleteRouteDialog extends StatefulWidget {
  const _DeleteRouteDialog({
    required this.routeId,
    required this.routeName,
  });

  final int routeId;
  final String routeName;

  @override
  State<_DeleteRouteDialog> createState() => _DeleteRouteDialogState();
}

class _DeleteRouteDialogState extends State<_DeleteRouteDialog> {
  bool _deleting = false;
  String? _error;

  Future<void> _submitDelete() async {
    setState(() {
      _deleting = true;
      _error = null;
    });

    try {
      await ApiClient.delete('/routes/${widget.routeId}');
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = ApiClient.formatErrorMessage(
          err,
          fallback: 'Gagal menghapus rute.',
        );
        _deleting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Hapus Rute',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Apakah Anda yakin ingin menghapus rute "${widget.routeName}"? Tindakan ini tidak dapat dibatalkan.',
            style: const TextStyle(fontSize: 13, color: AppColors.neutral600),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.statusRejected,
              ),
            ),
          ],
        ],
      ),
      actions: [
        AppButton(
          label: 'Batal',
          variant: AppButtonVariant.secondary,
          onPressed: _deleting ? null : () => Navigator.of(context).pop(false),
          compact: true,
        ),
        AppButton(
          label: _deleting ? 'Menghapus...' : 'Ya, Hapus',
          variant: AppButtonVariant.danger,
          loading: _deleting,
          onPressed: _submitDelete,
          compact: true,
        ),
      ],
    );
  }
}
