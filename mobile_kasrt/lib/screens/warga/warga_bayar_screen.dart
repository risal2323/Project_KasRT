import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../models/kategori_model.dart';
import '../../models/metode_model.dart';
import '../../models/user_model.dart';
import '../../services/kas_service.dart';
import '../../widgets/formatters.dart';

class WargaBayarScreen extends StatefulWidget {
  final UserModel user;
  final VoidCallback onSuccessPayment;
  final int refreshTrigger;

  const WargaBayarScreen({
    super.key,
    required this.user,
    required this.onSuccessPayment,
    this.refreshTrigger = 0,
  });

  @override
  State<WargaBayarScreen> createState() => _WargaBayarScreenState();
}

class _WargaBayarScreenState extends State<WargaBayarScreen> {
  final _formKey = GlobalKey<FormState>();
  final _kasService = KasService();
  final _picker = ImagePicker();

  final _periodeController = TextEditingController();
  final _catatanController = TextEditingController();

  List<KategoriModel> _kategoriList = [];
  List<MetodeModel> _metodeList = [];
  KategoriModel? _selectedKategori;
  MetodeModel? _selectedMetode;
  Uint8List? _buktiTransferBytes;
  String? _buktiFileName;

  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    _periodeController.text = '${months[now.month - 1]} ${now.year}';

    _loadInitialData();
  }

  @override
  void didUpdateWidget(covariant WargaBayarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadInitialData(silent: _kategoriList.isNotEmpty || _metodeList.isNotEmpty);
    }
  }

  @override
  void dispose() {
    _periodeController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final results = await Future.wait([
        _kasService.getKategori(),
        _kasService.getMetode(),
      ]);

      if (!mounted) return;
      final activeKategori = (results[0] as List<KategoriModel>).where((k) => k.isActive).toList();
      final metode = results[1] as List<MetodeModel>;

      setState(() {
        _kategoriList = activeKategori;
        _metodeList = metode;

        if (_kategoriList.isEmpty) {
          _selectedKategori = null;
        } else if (_selectedKategori == null || !_kategoriList.any((k) => k.id == _selectedKategori!.id)) {
          _selectedKategori = _kategoriList.first;
        }

        if (_metodeList.isEmpty) {
          _selectedMetode = null;
        } else if (_selectedMetode == null || !_metodeList.any((m) => m.id == _selectedMetode!.id)) {
          _selectedMetode = _metodeList.first;
        }

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (!silent) _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _buktiTransferBytes = bytes;
          _buktiFileName = picked.name;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih gambar: $e'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pilih Sumber Foto Bukti Transfer',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.photo_library_rounded, color: AppTheme.primary),
                ),
                title: const Text('Ambil dari Galeri HP', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: AppTheme.accent),
                ),
                title: const Text('Ambil Foto Kamera Langsung', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label berhasil disalin!'),
        backgroundColor: AppTheme.accent,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _submitPayment() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedKategori == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih jenis iuran terlebih dahulu'), backgroundColor: AppTheme.error),
      );
      return;
    }

    if (_selectedMetode == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih rekening tujuan transfer'), backgroundColor: AppTheme.error),
      );
      return;
    }

    if (_buktiTransferBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan upload foto bukti transfer'), backgroundColor: AppTheme.error),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _kasService.submitKasMasuk(
        userId: widget.user.id,
        kategoriId: _selectedKategori!.id,
        metodeId: _selectedMetode!.id,
        bulanTahun: _periodeController.text.trim(),
        nominal: _selectedKategori!.nominal,
        buktiTransferBytes: _buktiTransferBytes!,
        buktiFileName: _buktiFileName ?? 'bukti_transfer.jpg',
        catatan: _catatanController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _buktiTransferBytes = null;
        _buktiFileName = null;
        _catatanController.clear();
      });

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 48),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pembayaran Terkirim!',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 8),
              const Text(
                'Bukti transfer Anda telah masuk ke sistem Kas RT dengan status Menunggu Verifikasi oleh Bendahara.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.onSuccessPayment();
                  },
                  child: const Text('Lihat Riwayat Pembayaran'),
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim bukti pembayaran: $e'),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bayar Iuran Kas RT'),
        automaticallyImplyLeading: false,
      ),
      body: _isLoading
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
                        ElevatedButton(onPressed: _loadInitialData, child: const Text('Coba Lagi')),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Pilih Kategori Iuran
                        const Text(
                          'Pilih Jenis Iuran',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                        ),
                        const SizedBox(height: 8),
                        _buildKategoriDropdown(),
                        const SizedBox(height: 18),

                        // 2. Periode Tagihan
                        const Text(
                          'Periode Tagihan',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _periodeController,
                          decoration: const InputDecoration(
                            hintText: 'Contoh: November 2026',
                            prefixIcon: Icon(Icons.calendar_month_rounded, color: AppTheme.accent),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Periode tagihan wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 22),

                        // 3. Rekening & QRIS Resmi RT
                        const Text(
                          'Rekening & QRIS Resmi Kas RT',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                        ),
                        const SizedBox(height: 8),
                        _buildRekeningSection(),
                        const SizedBox(height: 22),

                        // 4. Upload Bukti Transfer
                        const Text(
                          'Upload Bukti Transfer',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                        ),
                        const SizedBox(height: 8),
                        _buildBuktiTransferPicker(),
                        const SizedBox(height: 18),

                        // 5. Catatan Tambahan (Opsional)
                        const Text(
                          'Catatan Warga (Opsional)',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _catatanController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            hintText: 'Tulis keterangan atau pesan tambahan jika ada...',
                            prefixIcon: Icon(Icons.note_alt_outlined, color: AppTheme.accent),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // 6. Tombol Submit
                        ElevatedButton(
                          onPressed: _isSubmitting ? null : _submitPayment,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            minimumSize: const Size.fromHeight(52),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.send_rounded, size: 20),
                                    SizedBox(width: 8),
                                    Text('Kirim Bukti Pembayaran', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildKategoriDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<KategoriModel>(
          value: _selectedKategori,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.accent),
          items: _kategoriList.map((kat) {
            return DropdownMenuItem<KategoriModel>(
              value: kat,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      kat.namaIuran,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    Formatters.rupiah(kat.nominal),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _selectedKategori = val;
              });
            }
          },
        ),
      ),
    );
  }

  Widget _buildRekeningSection() {
    if (_metodeList.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Belum ada rekening/QRIS kas RT terdaftar.', style: TextStyle(color: AppTheme.textMuted)),
        ),
      );
    }

    return Column(
      children: _metodeList.map((metode) {
        final isSelected = _selectedMetode?.id == metode.id;
        final hasQris = metode.qrisImageUrl != null && metode.qrisImageUrl!.isNotEmpty;

        return Card(
          elevation: isSelected ? 3 : 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isSelected ? AppTheme.accent : AppTheme.border,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              setState(() {
                _selectedMetode = metode;
              });
            },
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
                          color: AppTheme.accent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.account_balance_rounded, color: AppTheme.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              metode.namaBankEwallet,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textDark),
                            ),
                            Text(
                              'a.n. ${metode.atasNama}',
                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? AppTheme.primary : AppTheme.border,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? Center(
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          metode.nomorRekening,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                            color: AppTheme.textDark,
                          ),
                        ),
                        InkWell(
                          onTap: () => _copyToClipboard(metode.nomorRekening, 'Nomor Rekening'),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Row(
                              children: [
                                Icon(Icons.copy_rounded, size: 16, color: AppTheme.primary),
                                SizedBox(width: 4),
                                Text(
                                  'Salin',
                                  style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasQris) ...[
                    const SizedBox(height: 14),
                    const Center(
                      child: Text(
                        'Pindai QRIS Resmi:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textDark),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          ApiConfig.formatFileUrl(metode.qrisImageUrl),
                          height: 170,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return const SizedBox(
                              height: 170,
                              child: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) => const Text('QRIS tidak tersedia', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBuktiTransferPicker() {
    if (_buktiTransferBytes != null) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  _buktiTransferBytes!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _showImagePickerSheet,
                    icon: const Icon(Icons.change_circle_rounded, color: AppTheme.primary),
                    label: const Text('Ganti Foto', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _buktiTransferBytes = null;
                        _buktiFileName = null;
                      });
                    },
                    icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.error),
                    label: const Text('Hapus', style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: _showImagePickerSheet,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.accent.withValues(alpha: 0.5), width: 1.5),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_upload_rounded, size: 36, color: AppTheme.primary),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tekan untuk Unggah Bukti Transfer',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.primary),
            ),
            const SizedBox(height: 4),
            const Text(
              'Format JPG / PNG dari Galeri atau Kamera',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
