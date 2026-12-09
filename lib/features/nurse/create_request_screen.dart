import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_enums.dart';
import '../auth/auth_provider.dart';
import 'nurse_request_provider.dart';

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({
    super.key,
    this.initialCategory,
  });

  final ServiceCategory? initialCategory;

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _patientRefController = TextEditingController();
  final _destinationController = TextEditingController();
  final _mapsUrlController = TextEditingController();
  final _notesController = TextEditingController();

  late ServiceCategory _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory ?? ServiceCategory.discharge;
  }

  @override
  void dispose() {
    _patientRefController.dispose();
    _destinationController.dispose();
    _mapsUrlController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _validateMapsUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;

    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return 'Tautan harus diawali http:// atau https://';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty) {
      return 'Format tautan Google Maps tidak valid';
    }
    return null;
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null || user.wardId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun perawat belum terhubung dengan kamar/bangsal.'),
        ),
      );
      return;
    }

    final provider = context.read<NurseRequestProvider>();
    final created = await provider.createRequest(
      wardId: user.wardId!,
      nurseId: user.id,
      serviceCategory: _selectedCategory,
      patientRefCode: _patientRefController.text,
      destinationAddress: _destinationController.text,
      mapsReferUrl: _mapsUrlController.text,
      notes: _notesController.text,
    );

    if (!mounted) return;

    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Permintaan ${created.requestCode} berhasil dikirim untuk verifikasi Admin.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final ward = auth.currentWard;
    final isSubmitting = context.watch<NurseRequestProvider>().isSubmitting;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Request Ambulans'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.bed_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              ward?.displayName ?? 'Kamar/Bangsal tidak ditemukan',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDFA),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFCCFBF1)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.privacy_tip_outlined,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Privasi Data (Data Minimization): gunakan No. RM singkat atau kode referensi pasien, hindari mencantumkan NIK maupun diagnosa medis rinci.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.teal.shade900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ServiceCategory>(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Kategori Layanan',
                  prefixIcon: Icon(Icons.medical_services_outlined),
                ),
                items: ServiceCategory.values
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category.label),
                      ),
                    )
                    .toList(),
                onChanged: isSubmitting
                    ? null
                    : (value) {
                        if (value == null) return;
                        setState(() => _selectedCategory = value);
                      },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _patientRefController,
                enabled: !isSubmitting,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Kode Referensi Pasien / No. RM',
                  hintText: 'Contoh: RM-2026-0510',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Kode referensi pasien / No. RM wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _destinationController,
                enabled: !isSubmitting,
                minLines: 2,
                maxLines: 3,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Alamat Tujuan',
                  hintText: 'Masukkan alamat lengkap atau nama RS tujuan',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Alamat tujuan wajib diisi';
                  }
                  if (trimmed.length < 5) {
                    return 'Alamat tujuan minimal 5 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _mapsUrlController,
                enabled: !isSubmitting,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Tautan Google Maps (Opsional)',
                  hintText: 'https://maps.google.com/?q=...',
                  prefixIcon: Icon(Icons.map_outlined),
                ),
                validator: _validateMapsUrl,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notesController,
                enabled: !isSubmitting,
                minLines: 3,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Catatan Kondisi / Kebutuhan Khusus (Opsional)',
                  hintText:
                      'Contoh: Membutuhkan brankar, tabung oksigen portabel, atau pendampingan keluarga.',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: isSubmitting ? null : _handleSubmit,
                child: isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Kirim Permintaan Ambulans'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
