import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../models/kas_masuk_model.dart';
import '../../models/user_model.dart';
import '../../services/kas_service.dart';
import '../../widgets/formatters.dart';

class WargaRiwayatScreen extends StatefulWidget {
  final UserModel user;
  final int refreshTrigger;

  const WargaRiwayatScreen({
    super.key,
    required this.user,
    this.refreshTrigger = 0,
  });

  @override
  State<WargaRiwayatScreen> createState() => _WargaRiwayatScreenState();
}

class _WargaRiwayatScreenState extends State<WargaRiwayatScreen> {
  final _kasService = KasService();

  List<KasMasukModel> _allList = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Filter Status
  // 'Semua', 'pending', 'lunas', 'ditolak'
  String _selectedStatusFilter = 'Semua';

  final List<Map<String, String>> _statusOptions = [
    {'label': 'Semua', 'value': 'Semua'},
    {'label': 'Menunggu', 'value': 'pending'},
    {'label': 'Lunas', 'value': 'lunas'},
    {'label': 'Ditolak', 'value': 'ditolak'},
  ];

  @override
  void initState() {
    super.initState();
    _loadRiwayat();
  }

  @override
  void didUpdateWidget(covariant WargaRiwayatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadRiwayat(silent: _allList.isNotEmpty);
    }
  }

  Future<void> _loadRiwayat({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final list = await _kasService.getKasMasukByUser(widget.user.id);
      if (!mounted) return;
      setState(() {
        _allList = list;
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
    if (_selectedStatusFilter == 'Semua') {
      return _allList;
    }
    return _allList.where((item) => item.status == _selectedStatusFilter).toList();
  }

  void _showBuktiDialog(String imageUrl, String judul) {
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
                      'Bukti Transfer: $judul',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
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
                    return Container(
                      height: 220,
                      color: AppTheme.background,
                      child: const Center(
                        child: CircularProgressIndicator(color: AppTheme.primary),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 180,
                    color: AppTheme.background,
                    alignment: Alignment.center,
                    child: const Column(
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Pembayaran Saya'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filter Status Chips
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.white,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statusOptions.map((opt) {
                    final isSelected = _selectedStatusFilter == opt['value'];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(opt['label']!),
                        selected: isSelected,
                        selectedColor: AppTheme.primary,
                        backgroundColor: AppTheme.background,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppTheme.textDark,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 13,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedStatusFilter = opt['value']!;
                            });
                          }
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const Divider(height: 1, color: AppTheme.border),

            // Konten Riwayat
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadRiwayat,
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
                                  ElevatedButton(onPressed: _loadRiwayat, child: const Text('Coba Lagi')),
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
                                          color: AppTheme.accent.withValues(alpha: 0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.receipt_long_rounded, size: 44, color: AppTheme.accent),
                                      ),
                                      const SizedBox(height: 14),
                                      const Text(
                                        'Tidak ada data transaksi pembayaran',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textDark),
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Riwayat pembayaran iuran warga Anda akan ditampilkan di sini.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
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
                                  final isDitolak = item.status.toLowerCase() == 'ditolak';

                                  return Card(
                                    elevation: 1.5,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Baris Header: Nama Iuran + Status Badge
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.kategoriNamaIuran ?? 'Iuran Kas RT',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                    color: AppTheme.textDark,
                                                  ),
                                                ),
                                              ),
                                              Formatters.statusBadge(item.status),
                                            ],
                                          ),
                                          const SizedBox(height: 8),

                                          // Detail Periode & Nominal
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  const Icon(Icons.calendar_today_rounded, size: 14, color: AppTheme.textMuted),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Periode: ${item.bulanTahun}',
                                                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                                                  ),
                                                ],
                                              ),
                                              Text(
                                                Formatters.rupiah(item.nominal),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                  color: AppTheme.primary,
                                                ),
                                              ),
                                            ],
                                          ),

                                          // Bank & Tanggal Bayar
                                          const SizedBox(height: 6),
                                          Text(
                                            'Tujuan: ${item.metodeNamaBank ?? 'Rekening RT'} • ${Formatters.tanggal(item.createdAt)}',
                                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                          ),

                                          // Catatan Warga jika ada
                                          if (item.catatan != null && item.catatan!.isNotEmpty && !isDitolak) ...[
                                            const SizedBox(height: 8),
                                            Text(
                                              'Catatan Anda: "${item.catatan}"',
                                              style: const TextStyle(fontStyle: FontStyle.italic, color: AppTheme.textMuted, fontSize: 12),
                                            ),
                                          ],

                                          // Banner Peringatan jika status Ditolak
                                          if (isDitolak) ...[
                                            const SizedBox(height: 12),
                                            Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: AppTheme.error.withValues(alpha: 0.08),
                                                borderRadius: BorderRadius.circular(10),
                                                border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
                                              ),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  const Row(
                                                    children: [
                                                      Icon(Icons.info_outline_rounded, color: AppTheme.error, size: 16),
                                                      SizedBox(width: 6),
                                                      Text(
                                                        'Catatan Penolakan Bendahara:',
                                                        style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.error, fontSize: 12),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    item.catatan != null && item.catatan!.isNotEmpty
                                                        ? item.catatan!
                                                        : 'Bukti transfer tidak valid atau dana belum masuk rekening RT.',
                                                    style: const TextStyle(color: AppTheme.textDark, fontSize: 12),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],

                                          const SizedBox(height: 12),
                                          const Divider(height: 1, color: AppTheme.border),
                                          const SizedBox(height: 8),

                                          // Tombol Lihat Bukti Transfer
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              TextButton.icon(
                                                onPressed: () => _showBuktiDialog(
                                                  item.buktiTransferUrl,
                                                  item.kategoriNamaIuran ?? 'Iuran',
                                                ),
                                                icon: const Icon(Icons.image_outlined, size: 16, color: AppTheme.primary),
                                                label: const Text(
                                                  'Lihat Bukti Transfer',
                                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primary),
                                                ),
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
            ),
          ],
        ),
      ),
    );
  }
}
