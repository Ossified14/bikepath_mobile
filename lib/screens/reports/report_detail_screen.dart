import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/report.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/app_alert.dart';
import '../../widgets/app_badge.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import 'report_edit_screen.dart';

class ReportDetailScreen extends StatefulWidget {
  const ReportDetailScreen({super.key, required this.reportId});

  final int reportId;

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  Report? _report;
  bool _loading = true;
  String? _error;
  String? _infoMessage;
  bool _modified = false;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await ApiClient.get('/reports/${widget.reportId}');
      final data = res is Map<String, dynamic>
          ? (res['data'] ?? res['report'] ?? res)
          : null;
      if (data is! Map<String, dynamic>) {
        throw ApiException(message: 'Data tidak ditemukan', statusCode: 404);
      }
      if (!mounted) return;
      setState(() {
        _report = Report.fromJson(data);
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = ApiClient.formatErrorMessage(
          err,
          fallback: 'Gagal memuat detail laporan.',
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

  Future<void> _openEdit() async {
    final report = _report;
    if (report == null) return;

    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute<dynamic>(
        builder: (_) => ReportEditScreen(reportId: report.id),
      ),
    );

    if (!mounted) return;
    if (result is Report) {
      setState(() {
        _report = result;
        _modified = true;
        _infoMessage = 'Perubahan laporan berhasil disimpan.';
      });
    } else if (result is String && result.isNotEmpty) {
      setState(() {
        _infoMessage = result;
      });
      _loadReport();
    }
  }

  Future<void> _openVerifyDialog(String targetStatus) async {
    final report = _report;
    if (report == null) return;

    final updated = await showDialog<Report?>(
      context: context,
      builder: (_) => _VerifyReportDialog(
        reportId: report.id,
        targetStatus: targetStatus,
      ),
    );

    if (updated != null && mounted) {
      setState(() {
        _report = updated;
        _modified = true;
      });
    }
  }

  Future<void> _openDeleteDialog() async {
    final report = _report;
    if (report == null) return;

    final deleted = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteReportDialog(reportId: report.id),
    );

    if (deleted == true && mounted) {
      Navigator.of(context).pop('deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;
    final report = _report;
    final isOwner = user != null &&
        report != null &&
        report.ownerId != null &&
        user.id == report.ownerId;
    final isAdmin = user?.isAdmin ?? false;
    final isPending = report?.isPending ?? false;
    final resolvedPhoto = ApiClient.resolveMediaUrl(report?.photoUrl);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_modified ? _report : null);
      },
      child: Scaffold(
        backgroundColor: AppColors.neutral50,
        appBar: AppBar(
          title: Text('Detail Laporan #${widget.reportId}'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null || report == null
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
                      if (_infoMessage != null) ...[
                        AppAlert(
                          message: _infoMessage!,
                          type: AppAlertType.info,
                        ),
                        const SizedBox(height: 14),
                      ],
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Laporan #${report.id}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.neutral900,
                                  ),
                                ),
                                AppBadge(
                                  label: getReportStatusLabel(report.status),
                                  variant: AppBadge.fromReportStatus(
                                    report.status,
                                  ),
                                ),
                              ],
                            ),
                            if ((isOwner && isPending) ||
                                (isAdmin && isPending)) ...[
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  if (isOwner && isPending) ...[
                                    AppButton(
                                      label: 'Edit',
                                      variant: AppButtonVariant.secondary,
                                      onPressed: _openEdit,
                                      compact: true,
                                    ),
                                    AppButton(
                                      label: 'Hapus',
                                      variant: AppButtonVariant.secondary,
                                      onPressed: _openDeleteDialog,
                                      compact: true,
                                    ),
                                  ],
                                  if (isAdmin && isPending) ...[
                                    AppButton(
                                      label: 'Verifikasi',
                                      variant: AppButtonVariant.verified,
                                      onPressed: () =>
                                          _openVerifyDialog('verified'),
                                      compact: true,
                                    ),
                                    AppButton(
                                      label: 'Tolak',
                                      variant: AppButtonVariant.secondary,
                                      onPressed: () =>
                                          _openVerifyDialog('rejected'),
                                      compact: true,
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      AppCard(
                        padding: const EdgeInsets.all(14),
                        child: resolvedPhoto != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  resolvedPhoto,
                                  width: double.infinity,
                                  height: 240,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const _NoPhotoFallback(),
                                ),
                              )
                            : const _NoPhotoFallback(),
                      ),
                      const SizedBox(height: 14),
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Deskripsi Laporan',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              report.description,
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
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Lokasi & Informasi',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral900,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _DetailRow(
                              label: 'Alamat',
                              value: (report.address != null &&
                                      report.address!.trim().isNotEmpty)
                                  ? report.address!
                                  : 'Alamat belum tersedia',
                            ),
                            const Divider(),
                            _DetailRow(
                              label: 'Koordinat',
                              value:
                                  '${report.latitude}, ${report.longitude}',
                            ),
                            const Divider(),
                            _DetailRow(
                              label: 'Pelapor',
                              value: report.reporterName ?? 'Pengguna',
                            ),
                            const Divider(),
                            _DetailRow(
                              label: 'Dilaporkan pada',
                              value: formatDateId(report.createdAt),
                            ),
                            if (report.verifiedAt != null) ...[
                              const Divider(),
                              _DetailRow(
                                label: 'Ditinjau oleh',
                                value: report.verifierName ?? 'Admin',
                              ),
                              const Divider(),
                              _DetailRow(
                                label: 'Waktu tinjauan',
                                value: formatDateId(report.verifiedAt),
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

class _NoPhotoFallback extends StatelessWidget {
  const _NoPhotoFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.neutral100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.neutral200),
      ),
      alignment: Alignment.center,
      child: const Text(
        'Pelapor tidak melampirkan foto untuk laporan ini.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: AppColors.neutral600),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.neutral600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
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

class _VerifyReportDialog extends StatefulWidget {
  const _VerifyReportDialog({
    required this.reportId,
    required this.targetStatus,
  });

  final int reportId;
  final String targetStatus;

  @override
  State<_VerifyReportDialog> createState() => _VerifyReportDialogState();
}

class _VerifyReportDialogState extends State<_VerifyReportDialog> {
  bool _submitting = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final res = await ApiClient.patch(
        '/reports/${widget.reportId}/verify',
        body: {'status': widget.targetStatus},
      );
      final data = res is Map<String, dynamic>
          ? (res['data'] ?? res['report'] ?? res)
          : null;
      if (data is Map<String, dynamic>) {
        if (!mounted) return;
        Navigator.of(context).pop(Report.fromJson(data));
      } else {
        throw ApiException(message: 'Respons server tidak valid.');
      }
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = ApiClient.formatErrorMessage(
          err,
          fallback: 'Gagal memperbarui status laporan.',
        );
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVerify = widget.targetStatus == 'verified';

    return AlertDialog(
      title: Text(
        isVerify ? 'Verifikasi Laporan' : 'Tolak Laporan',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isVerify
                ? 'Apakah Anda yakin ingin memverifikasi laporan ini sebagai informasi jalur yang valid?'
                : 'Apakah Anda yakin ingin menolak laporan ini? Status akan berubah menjadi Ditolak.',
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
          onPressed:
              _submitting ? null : () => Navigator.of(context).pop(null),
          compact: true,
        ),
        AppButton(
          label: _submitting
              ? 'Memproses...'
              : (isVerify ? 'Ya, Verifikasi' : 'Ya, Tolak'),
          variant: isVerify ? AppButtonVariant.verified : AppButtonVariant.danger,
          loading: _submitting,
          onPressed: _submit,
          compact: true,
        ),
      ],
    );
  }
}

class _DeleteReportDialog extends StatefulWidget {
  const _DeleteReportDialog({required this.reportId});

  final int reportId;

  @override
  State<_DeleteReportDialog> createState() => _DeleteReportDialogState();
}

class _DeleteReportDialogState extends State<_DeleteReportDialog> {
  bool _deleting = false;
  String? _error;

  Future<void> _submitDelete() async {
    setState(() {
      _deleting = true;
      _error = null;
    });

    try {
      await ApiClient.delete('/reports/${widget.reportId}');
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        if (err.statusCode == 405) {
          _error =
              'Fitur hapus laporan belum tersedia di endpoint server saat ini.';
        } else {
          _error = ApiClient.formatErrorMessage(
            err,
            fallback: 'Gagal menghapus laporan.',
          );
        }
        _deleting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal menghapus laporan.';
        _deleting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Hapus Laporan',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Apakah Anda yakin ingin menghapus laporan ini? Tindakan ini tidak dapat dibatalkan.',
            style: TextStyle(fontSize: 13, color: AppColors.neutral600),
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
