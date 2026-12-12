import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../models/report.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/app_alert.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';

class ReportEditScreen extends StatefulWidget {
  const ReportEditScreen({super.key, required this.reportId});

  final int reportId;

  @override
  State<ReportEditScreen> createState() => _ReportEditScreenState();
}

class _ReportEditScreenState extends State<ReportEditScreen> {
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _loading = true;
  String? _loadError;
  bool _unauthorized = false;
  bool _notPending = false;

  Map<String, List<String>> _fieldErrors = {};
  String? _generalError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final res = await ApiClient.get('/reports/${widget.reportId}');
      final data = res is Map<String, dynamic>
          ? (res['data'] ?? res['report'] ?? res)
          : null;
      if (data is! Map<String, dynamic>) {
        throw ApiException(message: 'Data tidak ditemukan', statusCode: 404);
      }

      final report = Report.fromJson(data);
      if (!mounted) return;

      final currentUser = AuthScope.of(context).user;
      if (currentUser != null &&
          report.ownerId != null &&
          currentUser.id != report.ownerId) {
        setState(() {
          _unauthorized = true;
          _loading = false;
        });
        return;
      }

      if (!report.isPending) {
        setState(() {
          _notPending = true;
          _loading = false;
        });
        Future<void>.delayed(const Duration(milliseconds: 1200), () {
          if (mounted) {
            Navigator.of(context).pop(
              'Laporan sudah diproses (bukan status Menunggu) sehingga tidak dapat diubah.',
            );
          }
        });
        return;
      }

      _addressController.text = report.address ?? '';
      _descriptionController.text = report.description;
      setState(() {
        _loading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loadError = ApiClient.formatErrorMessage(
          err,
          fallback: 'Gagal memuat data laporan.',
        );
        _loading = false;
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (_descriptionController.text.trim().isEmpty) {
      setState(() {
        _fieldErrors = {
          'description': ['Deskripsi laporan wajib diisi.'],
        };
      });
      return;
    }

    setState(() {
      _fieldErrors = {};
      _generalError = null;
      _submitting = true;
    });

    try {
      final address = _addressController.text.trim();
      final res = await ApiClient.put(
        '/reports/${widget.reportId}',
        body: {
          'address': address.isEmpty ? null : address,
          'description': _descriptionController.text.trim(),
        },
      );
      final data = res is Map<String, dynamic>
          ? (res['data'] ?? res['report'] ?? res)
          : null;
      if (!mounted) return;
      if (data is Map<String, dynamic>) {
        Navigator.of(context).pop(Report.fromJson(data));
      } else {
        Navigator.of(context).pop('Perubahan laporan berhasil disimpan.');
      }
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        if (err.statusCode == 422 && err.errors != null) {
          _fieldErrors = err.errors!;
        } else {
          _generalError = ApiClient.formatErrorMessage(
            err,
            fallback: 'Gagal memperbarui laporan.',
          );
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError = 'Gagal memperbarui laporan.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.neutral50,
      appBar: AppBar(title: Text('Edit Laporan #${widget.reportId}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _loadError!,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.statusRejected,
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          label: 'Kembali',
                          variant: AppButtonVariant.secondary,
                          onPressed: () => Navigator.of(context).pop(),
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                )
              : _unauthorized
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: AppCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Akses Ditolak',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Anda hanya dapat mengubah laporan milik Anda sendiri.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.neutral600,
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
                    )
                  : _notPending
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: AppAlert(
                            message:
                                'Laporan ini sudah diverifikasi atau ditolak sehingga tidak dapat diedit. Mengalihkan kembali...',
                            type: AppAlertType.warning,
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (_generalError != null) ...[
                              AppAlert(
                                message: _generalError!,
                                type: AppAlertType.error,
                              ),
                              const SizedBox(height: 14),
                            ],
                            AppCard(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.neutral100,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.neutral200,
                                      ),
                                    ),
                                    child: const Text(
                                      'Foto dan titik koordinat lokasi tidak dapat diubah melalui halaman edit.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.neutral600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  AppTextField(
                                    label: 'Alamat Lokasi',
                                    controller: _addressController,
                                    hintText: 'Contoh: Jl. Dago No. 123, Bandung',
                                    maxLength: 255,
                                    errorText:
                                        _fieldErrors['address']?.firstOrNull,
                                  ),
                                  const SizedBox(height: 14),
                                  AppTextField(
                                    label: 'Deskripsi Masalah',
                                    controller: _descriptionController,
                                    maxLines: 5,
                                    errorText: _fieldErrors['description']
                                        ?.firstOrNull,
                                  ),
                                  const SizedBox(height: 20),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: AppButton(
                                          label: _submitting
                                              ? 'Menyimpan...'
                                              : 'Simpan Perubahan',
                                          onPressed: _handleSubmit,
                                          loading: _submitting,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      AppButton(
                                        label: 'Batal',
                                        variant: AppButtonVariant.secondary,
                                        onPressed: _submitting
                                            ? null
                                            : () => Navigator.of(context).pop(),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
    );
  }
}
