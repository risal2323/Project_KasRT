import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../models/metode_model.dart';
import '../../services/kas_service.dart';

class BendaharaMetodeScreen extends StatefulWidget {
  const BendaharaMetodeScreen({super.key});

  @override
  State<BendaharaMetodeScreen> createState() => _BendaharaMetodeScreenState();
}

class _BendaharaMetodeScreenState extends State<BendaharaMetodeScreen> {
  final _kasService = KasService();
  final _picker = ImagePicker();

  List<MetodeModel> _metodeList = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _kasService.getMetode();
      if (!mounted) return;
      setState(() {
        _metodeList = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _showFormDialog({MetodeModel? editItem}) {
    final formKey = GlobalKey<FormState>();
    final bankController = TextEditingController(text: editItem?.namaBankEwallet ?? '');
    final noRekController = TextEditingController(text: editItem?.nomorRekening ?? '');
    final anController = TextEditingController(text: editItem?.atasNama ?? '');
    Uint8List? selectedQrisBytes;
    String? selectedQrisFileName;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            editItem != null ? 'Edit Rekening / QRIS' : 'Tambah Rekening Kas RT',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Nama Bank / E-Wallet', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: bankController,
                      decoration: const InputDecoration(hintText: 'Contoh: Bank BCA / Mandiri / GoPay'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Nama bank wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),
                    const Text('Nomor Rekening / E-Wallet', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: noRekController,
                      decoration: const InputDecoration(hintText: 'Contoh: 8271-0092-3481'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Nomor rekening wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),
                    const Text('Atas Nama (Pemilik Rekening)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: anController,
                      decoration: const InputDecoration(hintText: 'Contoh: Kas RT 04 Budiarto'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Nama pemilik wajib diisi' : null,
                    ),
                    const SizedBox(height: 16),
                    const Text('Gambar QRIS (Opsional)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 8),
                    if (selectedQrisBytes != null) ...[
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            selectedQrisBytes!,
                            width: 200,
                            height: 200,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ] else if (editItem?.qrisImageUrl != null && editItem!.qrisImageUrl!.isNotEmpty) ...[
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            ApiConfig.formatFileUrl(editItem.qrisImageUrl),
                            width: 200,
                            height: 200,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                        icon: const Icon(Icons.qr_code_rounded, size: 18),
                        label: Text(selectedQrisBytes != null ? 'Ganti Gambar QRIS' : 'Pilih Gambar QRIS'),
                        onPressed: () async {
                          final picked = await _picker.pickImage(source: ImageSource.gallery);
                          if (picked != null) {
                            final bytes = await picked.readAsBytes();
                            setModalState(() {
                              selectedQrisBytes = bytes;
                              selectedQrisFileName = picked.name;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, minimumSize: const Size(90, 40)),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(ctx);

                try {
                  if (editItem != null) {
                    await _kasService.updateMetode(
                      editItem.id,
                      namaBankEwallet: bankController.text.trim(),
                      nomorRekening: noRekController.text.trim(),
                      atasNama: anController.text.trim(),
                      qrisImageBytes: selectedQrisBytes,
                      qrisImageFileName: selectedQrisFileName,
                    );
                  } else {
                    await _kasService.createMetode(
                      namaBankEwallet: bankController.text.trim(),
                      nomorRekening: noRekController.text.trim(),
                      atasNama: anController.text.trim(),
                      qrisImageBytes: selectedQrisBytes,
                      qrisImageFileName: selectedQrisFileName,
                    );
                  }
                  _loadData();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(editItem != null ? 'Metode pembayaran diperbarui' : 'Rekening berhasil ditambahkan'),
                      backgroundColor: AppTheme.success,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: AppTheme.error),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(MetodeModel item) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Hapus'),
        content: Text('Hapus rekening "${item.namaBankEwallet} - ${item.nomorRekening}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error, minimumSize: const Size(80, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _kasService.deleteMetode(item.id);
        _loadData();
        messenger.showSnackBar(
          const SnackBar(content: Text('Rekening berhasil dihapus'), backgroundColor: AppTheme.success),
        );
      } catch (e) {
        messenger.showSnackBar(
          SnackBar(content: Text('Gagal menghapus: $e'), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Rekening & QRIS'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showFormDialog(),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Tambah Rekening', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppTheme.primary,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
            : _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: AppTheme.error),
                          const SizedBox(height: 12),
                          Text(_errorMessage!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          ElevatedButton(onPressed: _loadData, child: const Text('Coba Lagi')),
                        ],
                      ),
                    ),
                  )
                : _metodeList.isEmpty
                    ? const Center(child: Text('Belum ada rekening/QRIS kas RT'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                        itemCount: _metodeList.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = _metodeList[index];
                          final hasQris = item.qrisImageUrl != null && item.qrisImageUrl!.isNotEmpty;

                          return Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primary.withValues(alpha: 0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.account_balance_rounded, color: AppTheme.primary, size: 24),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.namaBankEwallet,
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                            ),
                                            Text(
                                              'a.n. ${item.atasNama}',
                                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined, color: AppTheme.primary, size: 20),
                                        onPressed: () => _showFormDialog(editItem: item),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, color: AppTheme.error, size: 20),
                                        onPressed: () => _confirmDelete(item),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppTheme.background,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'No. Rekening: ${item.nomorRekening}',
                                      style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                  ),
                                  if (hasQris) ...[
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.network(
                                            ApiConfig.formatFileUrl(item.qrisImageUrl),
                                            width: 70,
                                            height: 70,
                                            fit: BoxFit.contain,
                                            errorBuilder: (context, error, stackTrace) => const Icon(Icons.qr_code, size: 40),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        const Text('QRIS aktif terpasang', style: TextStyle(color: AppTheme.accent, fontWeight: FontWeight.bold, fontSize: 12)),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
