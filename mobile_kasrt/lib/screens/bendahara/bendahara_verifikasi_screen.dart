import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../models/kas_masuk_model.dart';
import '../../services/kas_service.dart';
import '../../widgets/formatters.dart';

class BendaharaVerifikasiScreen extends StatefulWidget {
  final VoidCallback? onDataChanged;
  final int refreshTrigger;

  const BendaharaVerifikasiScreen({
    super.key,
    this.onDataChanged,
    this.refreshTrigger = 0,
  });

  @override
  State<BendaharaVerifikasiScreen> createState() => _BendaharaVerifikasiScreenState();
}

class _BendaharaVerifikasiScreenState extends State<BendaharaVerifikasiScreen> {
  final _kasService = KasService();

  List<KasMasukModel> _allKasMasuk = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Filter Status: 'pending', 'lunas', 'ditolak'
  String _selectedStatusFilter = 'pending';

  final List<Map<String, String>> _statusTabs = [
    {'label': 'Perlu Verifikasi', 'value': 'pending'},
    {'label': 'Disetujui', 'value': 'lunas'},
    {'label': 'Ditolak', 'value': 'ditolak'},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant BendaharaVerifikasiScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadData(silent: _allKasMasuk.isNotEmpty);
    }
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final list = await _kasService.getAllKasMasuk();
      if (!mounted) return;
      setState(() {
        _allKasMasuk = list;
        _errorMessage = null;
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

  List<KasMasukModel> get _filteredList {
    return _allKasMasuk.where((k) => k.status.toLowerCase() == _selectedStatusFilter).toList();
  }

  void _showBuktiDialog(String imageUrl, String namaWarga) {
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
                      'Bukti Transfer: $namaWarga',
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
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const SizedBox(
                      height: 200,
                      child: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => const SizedBox(
                    height: 160,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image, size: 40, color: AppTheme.textMuted),
                          SizedBox(height: 6),
                          Text('Gambar bukti transfer tidak dapat dimuat', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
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

  void _handleTerima(KasMasukModel item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Terima'),
        content: Text('Setujui pembayaran ${item.kategoriNamaIuran} dari ${item.userNamaKk} sebesar ${Formatters.rupiah(item.nominal)}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success, minimumSize: const Size(90, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _kasService.verifikasiKasMasuk(
          item.id,
          status: 'lunas',
          catatan: 'Pembayaran disetujui & diverifikasi oleh bendahara.',
        );
        _loadData(silent: true);
        widget.onDataChanged?.call();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pembayaran berhasil disetujui'), backgroundColor: AppTheme.success),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyetujui: $e'), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  void _handleTolak(KasMasukModel item) {
    final catatanController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Tolak Pembayaran Iuran', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Warga: ${item.userNamaKk} (${item.userNoRumah})',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 12),
              const Text('Alasan Penolakan:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: catatanController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Bukti transfer buram / nominal tidak sesuai / dana belum masuk rekening RT...',
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Alasan penolakan wajib ditulis' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error, minimumSize: const Size(90, 40)),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);

              try {
                await _kasService.verifikasiKasMasuk(
                  item.id,
                  status: 'ditolak',
                  catatan: catatanController.text.trim(),
                );
                _loadData(silent: true);
                widget.onDataChanged?.call();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Pembayaran berhasil ditolak'), backgroundColor: AppTheme.error),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Gagal menolak: $e'), backgroundColor: AppTheme.error),
                );
              }
            },
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Pembayaran Warga'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filter Tabs
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.white,
              child: Row(
                children: _statusTabs.map((tab) {
                  final isSelected = _selectedStatusFilter == tab['value'];
                  final count = _allKasMasuk.where((k) => k.status.toLowerCase() == tab['value']).length;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _selectedStatusFilter = tab['value']!;
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.primary : AppTheme.background,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              Text(
                                tab['label']!,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : AppTheme.textDark,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.white24 : Colors.grey.shade300,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  count.toString(),
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : AppTheme.textDark,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 1, color: AppTheme.border),

            // Daftar Kas Masuk
            Expanded(
              child: RefreshIndicator(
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
                        : _filteredList.isEmpty
                            ? Center(
                                child: SingleChildScrollView(
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primary.withValues(alpha: 0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.check_circle_outline, size: 40, color: AppTheme.primary),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Tidak ada data transaksi ${_selectedStatusFilter == 'pending' ? 'yang perlu diverifikasi' : 'pada filter ini'}',
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark, fontSize: 14),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _filteredList.length,
                                separatorBuilder: (context, index) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = _filteredList[index];
                                  final isPending = item.status.toLowerCase() == 'pending';

                                  return Card(
                                    elevation: 1.5,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Baris Header: Nama Warga + Status Badge
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      item.userNamaKk ?? 'Warga RT',
                                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                                    ),
                                                    Text(
                                                      'Rumah ${item.userNoRumah ?? '-'} • Periode ${item.bulanTahun}',
                                                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Formatters.statusBadge(item.status),
                                            ],
                                          ),
                                          const SizedBox(height: 12),

                                          // Rincian Jenis Iuran & Nominal
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                item.kategoriNamaIuran ?? 'Iuran',
                                                style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                                              ),
                                              Text(
                                                Formatters.rupiah(item.nominal),
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primary),
                                              ),
                                            ],
                                          ),

                                          // Catatan Warga jika ada
                                          if (item.catatan != null && item.catatan!.isNotEmpty) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              'Catatan: "${item.catatan}"',
                                              style: const TextStyle(fontStyle: FontStyle.italic, color: AppTheme.textMuted, fontSize: 12),
                                            ),
                                          ],

                                          const SizedBox(height: 12),
                                          const Divider(height: 1, color: AppTheme.border),
                                          const SizedBox(height: 10),

                                          // Baris Tombol Aksi
                                          Row(
                                            children: [
                                              // Tombol Lihat Bukti
                                              OutlinedButton.icon(
                                                style: OutlinedButton.styleFrom(
                                                  side: const BorderSide(color: AppTheme.primary),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                ),
                                                onPressed: () => _showBuktiDialog(item.buktiTransferUrl, item.userNamaKk ?? 'Warga'),
                                                icon: const Icon(Icons.image_outlined, size: 16, color: AppTheme.primary),
                                                label: const Text('Lihat Bukti', style: TextStyle(color: AppTheme.primary, fontSize: 12, fontWeight: FontWeight.bold)),
                                              ),
                                              const Spacer(),

                                              // Tombol Aksi Terima & Tolak (Khusus status pending)
                                              if (isPending) ...[
                                                OutlinedButton(
                                                  style: OutlinedButton.styleFrom(
                                                    foregroundColor: AppTheme.error,
                                                    side: const BorderSide(color: AppTheme.error),
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                  ),
                                                  onPressed: () => _handleTolak(item),
                                                  child: const Text('Tolak', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                                ),
                                                const SizedBox(width: 8),
                                                ElevatedButton(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: AppTheme.success,
                                                    foregroundColor: Colors.white,
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                                    minimumSize: const Size(0, 36),
                                                  ),
                                                  onPressed: () => _handleTerima(item),
                                                  child: const Text('Terima', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

