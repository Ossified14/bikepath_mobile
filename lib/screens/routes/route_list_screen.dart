import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/bike_route.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/app_badge.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import 'route_detail_screen.dart';

class RouteListScreen extends StatefulWidget {
  const RouteListScreen({super.key});

  @override
  State<RouteListScreen> createState() => _RouteListScreenState();
}

class _RouteListScreenState extends State<RouteListScreen> {
  List<BikeRoute> _routes = [];
  int _currentPage = 1;
  int _lastPage = 1;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRoutes(page: 1);
  }

  Future<void> _loadRoutes({required int page, bool append = false}) async {
    if (!append) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      setState(() {
        _loadingMore = true;
      });
    }

    try {
      final res = await ApiClient.get('/routes?page=$page');
      final rawList = res is List
          ? res
          : (res is Map<String, dynamic>
              ? (res['data'] ?? res['routes'] ?? [])
              : []);
      final parsed = (rawList as List)
          .whereType<Map<String, dynamic>>()
          .map(BikeRoute.fromJson)
          .toList();

      int current = page;
      int last = page;
      if (res is Map<String, dynamic> && res['meta'] is Map<String, dynamic>) {
        final meta = res['meta'] as Map<String, dynamic>;
        current = (meta['current_page'] as num?)?.toInt() ?? page;
        last = (meta['last_page'] as num?)?.toInt() ?? page;
      }

      if (!mounted) return;
      setState(() {
        _routes = append ? [..._routes, ...parsed] : parsed;
        _currentPage = current;
        _lastPage = last;
        _error = null;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = ApiClient.formatErrorMessage(
          err,
          fallback: 'Gagal memuat daftar rute.',
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _openDetail(BikeRoute route) async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute<dynamic>(
        builder: (_) => RouteDetailScreen(routeId: route.id),
      ),
    );

    if (!mounted) return;
    if (result == 'deleted') {
      setState(() {
        _routes.removeWhere((item) => item.id == route.id);
      });
    } else if (result is BikeRoute) {
      setState(() {
        final idx = _routes.indexWhere((item) => item.id == result.id);
        if (idx != -1) {
          _routes[idx] = result;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AuthScope.of(context).user;

    if (_loading) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const _RouteSkeletonCard(),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.statusRejected,
                  ),
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: 'Coba Lagi',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _loadRoutes(page: 1),
                  compact: true,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_routes.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadRoutes(page: 1),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.primary50,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.alt_route,
                      color: AppColors.primary500,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Belum ada rekaman rute',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Belum ada rekaman rute sepeda yang tersimpan saat ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.neutral600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadRoutes(page: 1),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Daftar Rute Sepeda',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.neutral900,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Jelajahi rekaman rute sepeda yang tersedia.',
            style: TextStyle(fontSize: 13, color: AppColors.neutral600),
          ),
          const SizedBox(height: 16),
          ..._routes.map((route) {
            final isOwner = currentUser != null &&
                route.createdById != null &&
                currentUser.id == route.createdById;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                onTap: () => _openDetail(route),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            route.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.neutral900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (isOwner)
                              AppBadge(
                                label: route.isPublished ? 'Publik' : 'Privat',
                                variant: route.isPublished
                                    ? AppBadgeVariant.verified
                                    : AppBadgeVariant.neutral,
                              ),
                            AppBadge(
                              label: getDifficultyLabel(route.difficulty),
                              variant: AppBadge.fromDifficulty(
                                route.difficulty,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (route.description != null &&
                        route.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        route.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.neutral600,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Jarak: ${formatDistanceKm(route.distance)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.neutral900,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Oleh ${route.creatorName ?? 'Pengguna'}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.neutral600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          if (_currentPage < _lastPage) ...[
            const SizedBox(height: 4),
            AppButton(
              label: _loadingMore ? 'Memuat...' : 'Muat Lebih Banyak',
              variant: AppButtonVariant.secondary,
              loading: _loadingMore,
              fullWidth: true,
              onPressed: () => _loadRoutes(page: _currentPage + 1, append: true),
            ),
          ],
        ],
      ),
    );
  }
}

class _RouteSkeletonCard extends StatelessWidget {
  const _RouteSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 16,
            width: 180,
            decoration: BoxDecoration(
              color: AppColors.neutral200,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 12,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.neutral100,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 12,
            width: 120,
            decoration: BoxDecoration(
              color: AppColors.neutral100,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}
