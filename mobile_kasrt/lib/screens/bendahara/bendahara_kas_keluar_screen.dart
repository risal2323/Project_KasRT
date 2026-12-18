import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../models/kas_keluar_model.dart';
import '../../models/user_model.dart';
import '../../services/kas_service.dart';
import '../../widgets/formatters.dart';

class BendaharaKasKeluarScreen extends StatefulWidget {
  final UserModel user;

  const BendaharaKasKeluarScreen({super.key, required this.user});

  @override
  State<BendaharaKasKeluarScreen> createState() => _BendaharaKasKeluarScreenState();
}

class _BendaharaKasKeluarScreenState extends State<BendaharaKasKeluarScreen> {
  final _kasService = KasService();
  final _picker = ImagePicker();

  List<KasKeluarModel> _keluarList = [];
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
      final list = await _kasService.getKasKeluar();
      if (!mounted) return;
      setState(() {
        _keluarList = list;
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

  void _showFormDialog({KasKeluarModel? editItem}) {
    final formKey = GlobalKey<FormState>();
    final keperluanController = TextEditingController(text: editItem?.keperluan ?? '');
    final nominalController = TextEditingController(text: editItem != null ? editItem.nominal.toString() : '');
    final keteranganController = TextEditingController(text: editItem?.keterangan ?? '');
    DateTime selectedDate = editItem != null ? DateTime.tryParse(editItem.tanggal) ?? DateTime.now() : DateTime.now();
    Uint8List? notaBytes;
    String? notaFileName;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            editItem != null ? 'Edit Pengeluaran Kas' : 'Catat Pengeluaran Baru',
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
                  const Text('Keperluan Pengeluaran', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: keperluanController,
                    decoration: const InputDecoration(hintText: 'Contoh: Perbaikan Lampu Pos Ronda'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Keperluan wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),
                  const Text('Nominal Pengeluaran (Rp)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: nominalController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'Contoh: 75000'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Nominal wajib diisi';
                      if (int.tryParse(v.trim()) == null) return 'Nominal harus angka';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text('Tanggal Pengeluaran', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setModalState(() => selectedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(DateFormat('dd MMMM yyyy').format(selectedDate)),
                          const Icon(Icons.calendar_today_rounded, size: 18, color: AppTheme.accent),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Keterangan Tambahan (Opsional)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: keteranganController,
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'Toko, no struk, atau rincian item...'),
                  ),
                  const SizedBox(height: 16),
                  const Text('Foto Nota / Kuitansi (Opsional)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 8),
                  if (notaBytes != null) ...[
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(notaBytes!, height: 150, width: 200, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ] else if (editItem?.buktiNotaUrl != null && editItem!.buktiNotaUrl!.isNotEmpty) ...[
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          ApiConfig.formatFileUrl(editItem.buktiNotaUrl),
                          height: 150,
                          width: 200,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                      icon: const Icon(Icons.receipt_long_rounded, size: 18),
                      label: Text(notaBytes != null ? 'Ganti Foto Nota' : 'Pilih Foto Nota'),
                      onPressed: () async {
                        final picked = await _picker.pickImage(source: ImageSource.gallery);
                        if (picked != null) {
                          final bytes = await picked.readAsBytes();
                          setModalState(() {
                            notaBytes = bytes;
                            notaFileName = picked.name;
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
                  final nominal = int.parse(nominalController.text.trim());
                  final tanggalStr = DateFormat('yyyy-MM-dd').format(selectedDate);

                  if (editItem != null) {
                    await _kasService.updateKasKeluar(
                      editItem.id,
                      keperluan: keperluanController.text.trim(),
                      nominal: nominal,
                      tanggal: tanggalStr,
                      keterangan: keteranganController.text.trim(),
                      userId: widget.user.id,
                      buktiNotaBytes: notaBytes,
                      buktiNotaFileName: notaFileName,
                    );
                  } else {
                    await _kasService.createKasKeluar(
                      keperluan: keperluanController.text.trim(),
                      nominal: nominal,
                      tanggal: tanggalStr,
                      keterangan: keteranganController.text.trim(),
                      userId: widget.user.id,
                      buktiNotaBytes: notaBytes,
                      buktiNotaFileName: notaFileName,
                    );
                  }
                  _loadData();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(editItem != null ? 'Pengeluaran diperbarui' : 'Pengeluaran kas berhasil dicatat'),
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

  void _showBuktiDialog(String imageUrl, String keperluan) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Bukti Nota: $keperluan',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  ApiConfig.formatFileUrl(imageUrl),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 40),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(KasKeluarModel item) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Hapus'),
        content: Text('Hapus pengeluaran "${item.keperluan}" sebesar ${Formatters.rupiah(item.nominal)}?'),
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
        await _kasService.deleteKasKeluar(item.id);
        _loadData();
        messenger.showSnackBar(
          const SnackBar(content: Text('Pengeluaran berhasil dihapus'), backgroundColor: AppTheme.success),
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
        title: const Text('Catat Kas Keluar'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showFormDialog(),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Catat Pengeluaran', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                : _keluarList.isEmpty
                    ? const Center(child: Text('Belum ada catatan pengeluaran kas RT'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                        itemCount: _keluarList.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = _keluarList[index];
                          final hasNota = item.buktiNotaUrl != null && item.buktiNotaUrl!.isNotEmpty;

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
                                          color: AppTheme.error.withValues(alpha: 0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.receipt_long_rounded, color: AppTheme.error, size: 22),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.keperluan,
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                            ),
                                            Text(
                                              Formatters.tanggal(item.tanggal),
                                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '- ${Formatters.rupiah(item.nominal)}',
                                        style: const TextStyle(
                                          color: AppTheme.error,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (item.keterangan != null && item.keterangan!.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      'Keterangan: ${item.keterangan!}',
                                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 12, fontStyle: FontStyle.italic),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  const Divider(height: 1, color: AppTheme.border),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      if (hasNota)
                                        TextButton.icon(
                                          onPressed: () => _showBuktiDialog(item.buktiNotaUrl!, item.keperluan),
                                          icon: const Icon(Icons.image, size: 16, color: AppTheme.primary),
                                          label: const Text('Lihat Nota', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.primary)),
                                        )
                                      else
                                        const Text('Tanpa nota', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                      Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.edit_outlined, color: AppTheme.primary, size: 20),
                                            tooltip: 'Edit',
                                            onPressed: () => _showFormDialog(editItem: item),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline, color: AppTheme.error, size: 20),
                                            tooltip: 'Hapus',
                                            onPressed: () => _confirmDelete(item),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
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
