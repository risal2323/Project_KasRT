import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../models/dashboard_model.dart';
import '../../models/kas_keluar_model.dart';
import '../../models/kas_masuk_model.dart';
import '../../models/user_model.dart';
import '../../services/kas_service.dart';
import '../../widgets/formatters.dart';

class WargaHomeScreen extends StatefulWidget {
  final UserModel user;
  final VoidCallback onNavigateToBayar;
  final int refreshTrigger;

  const WargaHomeScreen({
    super.key,
    required this.user,
    required this.onNavigateToBayar,
    this.refreshTrigger = 0,
  });

  @override
  State<WargaHomeScreen> createState() => _WargaHomeScreenState();
}

class _WargaHomeScreenState extends State<WargaHomeScreen> {
  final _kasService = KasService();

  DashboardModel? _dashboard;
  List<KasKeluarModel> _kasKeluarList = [];
  KasMasukModel? _currentMonthPayment;
  bool _isLoading = true;
  String? _errorMessage;

  static const List<String> _monthNames = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  String get _currentPeriodeString {
    final now = DateTime.now();
    return '${_monthNames[now.month - 1]} ${now.year}';
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant WargaHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadData(silent: _dashboard != null);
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
      final results = await Future.wait([
        _kasService.getDashboard(),
        _kasService.getKasKeluar(),
        _kasService.getKasMasukByUser(widget.user.id),
      ]);

      if (!mounted) return;

      final myPayments = results[2] as List<KasMasukModel>;
      final currentPeriode = _currentPeriodeString.toLowerCase();
      final currentMonthIdx = DateTime.now().month;
      final currentYear = DateTime.now().year;

      KasMasukModel? matchedPayment;
      for (final p in myPayments) {
        final pBulanTahun = p.bulanTahun.trim().toLowerCase();
        bool match = false;
        if (pBulanTahun == currentPeriode) {
          match = true;
        } else if (p.createdAt != null) {
          final dt = DateTime.tryParse(p.createdAt!);
          if (dt != null && dt.year == currentYear && dt.month == currentMonthIdx) {
            match = true;
          }
        }

        if (match) {
          if (p.status == 'lunas') {
            matchedPayment = p;
            break;
          } else if (p.status == 'pending') {
            matchedPayment = p;
          } else {
            matchedPayment ??= p;
          }
        }
      }

      setState(() {
        _dashboard = results[0] as DashboardModel;
        _kasKeluarList = results[1] as List<KasKeluarModel>;
        _currentMonthPayment = matchedPayment;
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
                      height: 200,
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
                        Text('Gambar nota tidak dapat dimuat', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    minimumSize: const Size.fromHeight(42),
                  ),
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
      body: SafeArea(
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
                            const Icon(Icons.wifi_off_rounded, size: 54, color: AppTheme.error),
                            const SizedBox(height: 12),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppTheme.textDark, fontSize: 14),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _loadData,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Muat Ulang'),
                              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
                            ),
                          ],
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Header Sapaan Warga
                          _buildHeader(),
                          const SizedBox(height: 20),

                          // 2. Kartu Hijau Utama Kas RT
                          _buildMainBalanceCard(),
                          const SizedBox(height: 20),

                          // 3. Kartu Status Tagihan & Ajakan Bayar
                          _buildTagihanCard(),
                          const SizedBox(height: 24),

                          // 4. Daftar Riwayat Pengeluaran RT (Transparansi)
                          _buildPengeluaranSection(),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, ${widget.user.namaKk}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.home_rounded, size: 16, color: AppTheme.accent),
                  const SizedBox(width: 4),
                  Text(
                    'Rumah No. ${widget.user.noRumah} • Warga RT',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppTheme.accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.accent.withValues(alpha: 0.3)),
          ),
          child: const Icon(Icons.person_rounded, color: AppTheme.primary, size: 26),
        ),
      ],
    );
  }

  Widget _buildMainBalanceCard() {
    final saldo = _dashboard?.saldoAkhir ?? 0;
    final totalMasuk = _dashboard?.totalPemasukan ?? 0;
    final totalKeluar = _dashboard?.totalPengeluaran ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primary, AppTheme.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL SALDO KAS RT TERKUMPUL',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified, color: Colors.white, size: 13),
                    SizedBox(width: 4),
                    Text(
                      'Kas Transparan',
                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            Formatters.rupiah(saldo),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 18),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              // Pemasukan
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_downward_rounded, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pemasukan',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11),
                          ),
                          Text(
                            Formatters.rupiah(totalMasuk),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 30, width: 1, color: Colors.white24),
              const SizedBox(width: 14),
              // Pengeluaran
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pengeluaran',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11),
                          ),
                          Text(
                            Formatters.rupiah(totalKeluar),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTagihanCard() {
    final payment = _currentMonthPayment;
    final status = payment?.status; // 'lunas', 'pending', 'ditolak', or null

    Color badgeBgColor;
    Color badgeTextColor;
    String badgeText;
    IconData badgeIcon;
    String statusDesc;

    if (status == 'lunas') {
      badgeBgColor = AppTheme.success.withValues(alpha: 0.15);
      badgeTextColor = AppTheme.success;
      badgeText = 'LUNAS BULAN INI';
      badgeIcon = Icons.check_circle_rounded;
      final tglVerif = payment?.createdAt != null
          ? Formatters.tanggal(payment!.createdAt)
          : 'Terverifikasi';
      statusDesc = 'Terima kasih, iuran $_currentPeriodeString telah diverifikasi lunas ($tglVerif).';
    } else if (status == 'pending') {
      badgeBgColor = Colors.orange.withValues(alpha: 0.15);
      badgeTextColor = Colors.orange.shade800;
      badgeText = 'MENUNGGU VERIFIKASI BENDAHARA';
      badgeIcon = Icons.hourglass_top_rounded;
      statusDesc = 'Bukti pembayaran $_currentPeriodeString sedang ditinjau oleh Bendahara RT.';
    } else if (status == 'ditolak') {
      badgeBgColor = AppTheme.error.withValues(alpha: 0.15);
      badgeTextColor = AppTheme.error;
      badgeText = 'DITOLAK';
      badgeIcon = Icons.cancel_rounded;
      final alasan = (payment?.catatan != null && payment!.catatan!.trim().isNotEmpty)
          ? ' Alasan: "${payment.catatan}"'
          : '';
      statusDesc = 'Pembayaran $_currentPeriodeString ditolak oleh bendahara.$alasan Silakan periksa kembali dan kirim ulang bukti.';
    } else {
      badgeBgColor = Colors.orange.withValues(alpha: 0.15);
      badgeTextColor = Colors.orange.shade800;
      badgeText = 'BELUM BAYAR BULAN INI';
      badgeIcon = Icons.info_outline_rounded;
      statusDesc = 'Tagihan iuran $_currentPeriodeString belum dibayarkan. Mari jaga kebersihan dan keamanan lingkungan bersama.';
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.receipt_long_rounded, color: AppTheme.accent, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Iuran Wajib Warga RT',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                          ),
                          Text(
                            _currentPeriodeString,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Badge Status
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: badgeBgColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(badgeIcon, size: 14, color: badgeTextColor),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: badgeTextColor,
                                  letterSpacing: 0.3,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        statusDesc,
                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (status == 'lunas')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.success.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_outline, color: AppTheme.success, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Iuran Anda bulan ini sudah lunas terverifikasi',
                      style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ],
                ),
              )
            else if (status == 'pending')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.access_time_rounded, color: Colors.orange.shade800, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Menunggu verifikasi bendahara RT',
                      style: TextStyle(color: Colors.orange.shade900, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ],
                ),
              )
            else if (status == 'ditolak')
              ElevatedButton.icon(
                onPressed: widget.onNavigateToBayar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.error,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Kirim Ulang Bukti', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              )
            else
              ElevatedButton(
                onPressed: widget.onNavigateToBayar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.payment_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Bayar Iuran Sekarang', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPengeluaranSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Transparansi Pengeluaran RT',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark),
            ),
            Text(
              '${_kasKeluarList.length} Transaksi',
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_kasKeluarList.isEmpty)
          Card(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              child: const Column(
                children: [
                  Icon(Icons.inbox_rounded, size: 40, color: AppTheme.textMuted),
                  SizedBox(height: 8),
                  Text(
                    'Belum ada riwayat pengeluaran kas RT',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _kasKeluarList.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = _kasKeluarList[index];
              final hasNota = item.buktiNotaUrl != null && item.buktiNotaUrl!.isNotEmpty;

              return Card(
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.error.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.shopping_bag_outlined, color: AppTheme.error, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.keperluan,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textDark),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              Formatters.tanggal(item.tanggal),
                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                            ),
                            if (item.keterangan != null && item.keterangan!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                item.keterangan!,
                                style: const TextStyle(color: AppTheme.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '- ${Formatters.rupiah(item.nominal)}',
                            style: const TextStyle(
                              color: AppTheme.error,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (hasNota)
                            InkWell(
                              onTap: () => _showBuktiDialog(item.buktiNotaUrl!, item.keperluan),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.image, size: 12, color: AppTheme.primary),
                                    SizedBox(width: 4),
                                    Text(
                                      'Cek Bukti',
                                      style: TextStyle(color: AppTheme.primary, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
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
      ],
    );
  }
}
