import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../models/report.dart';
import '../../services/api_client.dart';
import '../../widgets/app_alert.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({super.key});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();

  Uint8List? _photoBytes;
  String? _photoName;

  Map<String, List<String>> _fieldErrors = {};
  String? _generalError;
  bool _submitting = false;

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoName = picked.name;
        _fieldErrors = Map.of(_fieldErrors)..remove('photo');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError = 'Gagal mengambil foto. Periksa izin kamera/galeri.';
      });
    }
  }

  Future<void> _handleSubmit() async {
    final errors = <String, List<String>>{};

    final lat = double.tryParse(_latController.text.trim());
    final lng = double.tryParse(_lngController.text.trim());

    if (lat == null || lat < -90 || lat > 90) {
      errors['latitude'] = ['Latitude wajib berupa angka (-90 sampai 90).'];
    }
    if (lng == null || lng < -180 || lng > 180) {
      errors['longitude'] = [
        'Longitude wajib berupa angka (-180 sampai 180).',
      ];
    }
    if (_descriptionController.text.trim().isEmpty) {
      errors['description'] = ['Deskripsi laporan wajib diisi.'];
    }

    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors = errors;
        _generalError = null;
      });
      return;
    }

    setState(() {
      _fieldErrors = {};
      _generalError = null;
      _submitting = true;
    });

    try {
      final fields = <String, String>{
        'latitude': lat.toString(),
        'longitude': lng.toString(),
        'description': _descriptionController.text.trim(),
      };
      final address = _addressController.text.trim();
      if (address.isNotEmpty) {
        fields['address'] = address;
      }

      final res = await ApiClient.postMultipart(
        '/reports',
        fields: fields,
        fileField: _photoBytes != null ? 'photo' : null,
        fileBytes: _photoBytes,
        fileName: _photoName,
      );

      final data = res is Map<String, dynamic>
          ? (res['data'] ?? res['report'] ?? res)
          : null;
      final created = data is Map<String, dynamic>
          ? Report.fromJson(data)
          : const Report(
              id: 0,
              latitude: 0,
              longitude: 0,
              description: '',
              status: 'pending',
            );

      if (!mounted) return;
      Navigator.of(context).pop(created);
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        if (err.statusCode == 422 && err.errors != null) {
          _fieldErrors = err.errors!;
        } else {
          _generalError = ApiClient.formatErrorMessage(
            err,
            fallback: 'Gagal mengirim laporan.',
          );
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError = 'Gagal mengirim laporan.';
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
    final photoError = _fieldErrors['photo']?.firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.neutral50,
      appBar: AppBar(title: const Text('Buat Laporan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_generalError != null) ...[
            AppAlert(message: _generalError!, type: AppAlertType.error),
            const SizedBox(height: 14),
          ],
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lokasi Laporan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.neutral900,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Masukkan koordinat lokasi dan alamat kejadian (tampilan peta belum diaktifkan).',
                  style: TextStyle(fontSize: 12, color: AppColors.neutral600),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Latitude',
                        controller: _latController,
                        hintText: '-6.9175',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        errorText: _fieldErrors['latitude']?.firstOrNull,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        label: 'Longitude',
                        controller: _lngController,
                        hintText: '107.6191',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        errorText: _fieldErrors['longitude']?.firstOrNull,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Alamat Lokasi (opsional)',
                  controller: _addressController,
                  hintText: 'Contoh: Jl. Dago No. 123, Bandung',
                  maxLength: 255,
                  errorText: _fieldErrors['address']?.firstOrNull,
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
                  'Foto Kondisi Jalur (opsional)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.neutral900,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Format JPG, PNG, atau WebP (maksimal 5 MB).',
                  style: TextStyle(fontSize: 12, color: AppColors.neutral600),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    AppButton(
                      label: 'Ambil Foto',
                      icon: Icons.photo_camera_outlined,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _pickPhoto(ImageSource.camera),
                      compact: true,
                    ),
                    AppButton(
                      label: 'Pilih dari Galeri',
                      icon: Icons.photo_library_outlined,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _pickPhoto(ImageSource.gallery),
                      compact: true,
                    ),
                  ],
                ),
                if (photoError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    photoError,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.statusRejected,
                    ),
                  ),
                ],
                if (_photoBytes != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      _photoBytes!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _photoName ?? 'foto_laporan.jpg',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.neutral600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _photoBytes = null;
                            _photoName = null;
                          });
                        },
                        child: const Text(
                          'Hapus foto',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.statusRejected,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Deskripsi Masalah',
                  controller: _descriptionController,
                  hintText:
                      'Jelaskan kondisi jalur sepeda, misalnya jalan berlubang atau terhalang parkir liar...',
                  maxLines: 4,
                  errorText: _fieldErrors['description']?.firstOrNull,
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: _submitting ? 'Mengirim Laporan...' : 'Kirim Laporan',
                  onPressed: _handleSubmit,
                  loading: _submitting,
                  fullWidth: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
