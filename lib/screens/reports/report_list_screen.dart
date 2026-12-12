import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/report.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/app_badge.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import 'report_detail_screen.dart';
import 'report_form_screen.dart';

class ReportListScreen extends StatefulWidget {
  const ReportListScreen({
    super.key,
    this.initialStatusFilter = 'all',
    this.onPendingCountChanged,
  });

  final String initialStatusFilter;
  final ValueChanged<int>? onPendingCountChanged;

  @override
  State<ReportListScreen> createState() => _ReportListScreenState();
}

class _ReportListScreenState extends State<ReportListScreen> {
  static const List<({String value, String label})> _filters = [
    (value: 'all', label: 'Semua'),
    (value: 'pending', label: 'Menunggu'),
    (value: 'verified', label: 'Terverifikasi'),
    (value: 'rejected', label: 'Ditolak'),
  ];

  late String _activeFilter;
  List<Report> _reports = [];
  int _currentPage = 1;
  int _lastPage = 1;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _activeFilter = widget.initialStatusFilter;
    _loadReports(page: 1);
  }

  @override
  void didUpdateWidget(covariant ReportListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatusFilter != widget.initialStatusFilter) {
      setState(() {
        _activeFilter = widget.initialStatusFilter;
      });
    }
  }

  void _notifyPendingCount(List<Report> list) {
    final count = list.where((r) => r.status == 'pending').length;
    widget.onPendingCountChanged?.call(count);
  }

  Future<void> _loadReports({required int page, bool append = false}) async {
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
      final res = await ApiClient.get('/reports?page=$page');
      final rawList = res is List
          ? res
          : (res is Map<String, dynamic> ? (res['data'] ?? []) : []);
      final parsed = (rawList as List)
          .whereType<Map<String, dynamic>>()
          .map(Report.fromJson)
          .toList();

      int current = page;
      int last = page;
      if (res is Map<String, dynamic> && res['meta'] is Map<String, dynamic>) {
        final meta = res['meta'] as Map<String, dynamic>;
        current = (meta['current_page'] as num?)?.toInt() ?? page;
        last = (meta['last_page'] as num?)?.toInt() ?? page;
      }

      if (!mounted) return;
      final nextReports = append ? [..._reports, ...parsed] : parsed;
      setState(() {
        _reports = nextReports;
        _currentPage = current;
        _lastPage = last;
        _error = null;
      });
      _notifyPendingCount(nextReports);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = ApiClient.formatErrorMessage(
          err,
          fallback: 'Gagal memuat daftar laporan.',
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

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context).push<Report?>(
      MaterialPageRoute<Report?>(
        builder: (_) => const ReportFormScreen(),
      ),
    );
    if (created != null && mounted) {
      _loadReports(page: 1);
    }
  }

  Future<void> _openDetail(Report report) async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute<dynamic>(
        builder: (_) => ReportDetailScreen(reportId: report.id),
      ),
    );

    if (!mounted) return;
    if (result == 'deleted') {
      setState(() {
        _reports.removeWhere((r) => r.id == report.id);
      });
      _notifyPendingCount(_reports);
    } else if (result is Report) {
      setState(() {
        final idx = _reports.indexWhere((r) => r.id == result.id);
        if (idx != -1) {
          _reports[idx] = result;
        }
      });
      _notifyPendingCount(_reports);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = AuthScope.of(context).user?.isAdmin ?? false;

    final counts = <String, int>{
      'all': _reports.length,
      'pending': _reports.where((r) => r.status == 'pending').length,
      'verified': _reports.where((r) => r.status == 'verified').length,
      'rejected': _reports.where((r) => r.status == 'rejected').length,
    };

    final displayed = !isAdmin || _activeFilter == 'all'
        ? _reports
        : _reports.where((r) => r.status == _activeFilter).toList();

    return RefreshIndicator(
      onRefresh: () => _loadReports(page: 1),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAdmin ? 'Laporan Jalur Masuk' : 'Laporan Saya',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.neutral900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAdmin
                          ? 'Tinjau dan verifikasi laporan kondisi jalur sepeda.'
                          : 'Pantau status laporan kondisi jalur yang Anda kirim.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.neutral600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AppButton(
                label: 'Buat Laporan',
                onPressed: _openCreateForm,
                compact: true,
              ),
            ],
          ),
          if (isAdmin && !_loading && _error == null) ...[
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((filter) {
                  final selected = _activeFilter == filter.value;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${filter.label} (${counts[filter.value]})'),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          _activeFilter = filter.value;
                        });
                      },
                      showCheckmark: false,
                      selectedColor: AppColors.primary500,
                      backgroundColor: AppColors.white,
                      side: BorderSide(
                        color: selected
                            ? AppColors.primary500
                            : AppColors.neutral200,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: selected
                            ? AppColors.white
                            : AppColors.neutral600,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_loading)
            ...List.generate(
              3,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: _ReportSkeletonCard(),
              ),
            )
          else if (_error != null)
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.statusRejected,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Coba Lagi',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _loadReports(page: 1),
                    compact: true,
                  ),
                ],
              ),
            )
          else if (displayed.isEmpty)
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
                      Icons.warning_amber_rounded,
                      color: AppColors.primary500,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _reports.isEmpty
                        ? 'Belum ada laporan'
                        : 'Tidak ada laporan pada filter ini',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _reports.isEmpty
                        ? 'Belum ada laporan kondisi jalur sepeda. Buat laporan baru jika menemukan hambatan.'
                        : 'Ubah filter status di atas untuk melihat laporan lainnya.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.neutral600,
                    ),
                  ),
                  if (_reports.isEmpty) ...[
                    const SizedBox(height: 16),
                    AppButton(
                      label: 'Buat Laporan Pertama',
                      onPressed: _openCreateForm,
                      compact: true,
                    ),
                  ],
                ],
              ),
            )
          else ...[
            ...displayed.map((report) {
              final resolvedPhoto = ApiClient.resolveMediaUrl(report.photoUrl);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  onTap: () => _openDetail(report),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (resolvedPhoto != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            resolvedPhoto,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const _EmptyPhotoBox(),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ] else ...[
                        const _EmptyPhotoBox(),
                        const SizedBox(height: 12),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          AppBadge(
                            label: getReportStatusLabel(report.status),
                            variant: AppBadge.fromReportStatus(report.status),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              formatDateId(report.createdAt),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.neutral600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        (report.address != null &&
                                report.address!.trim().isNotEmpty)
                            ? report.address!
                            : '${report.latitude}, ${report.longitude}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.neutral900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.neutral600,
                          height: 1.4,
                        ),
                      ),
                      if (isAdmin) ...[
                        const SizedBox(height: 10),
                        const Divider(),
                        const SizedBox(height: 8),
                        Text(
                          'Pelapor: ${report.reporterName ?? 'Pengguna'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.neutral600,
                          ),
                        ),
                      ],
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
                onPressed: () =>
                    _loadReports(page: _currentPage + 1, append: true),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _EmptyPhotoBox extends StatelessWidget {
  const _EmptyPhotoBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.neutral100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.neutral200),
      ),
      alignment: Alignment.center,
      child: const Text(
        'Tidak ada foto',
        style: TextStyle(fontSize: 12, color: AppColors.neutral600),
      ),
    );
  }
}

class _ReportSkeletonCard extends StatelessWidget {
  const _ReportSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 130,
            decoration: BoxDecoration(
              color: AppColors.neutral100,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 14,
            width: 120,
            decoration: BoxDecoration(
              color: AppColors.neutral200,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 12,
            width: double.infinity,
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
