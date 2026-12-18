import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../config/app_theme.dart';
import '../../models/dashboard_model.dart';
import '../../models/user_model.dart';
import '../../services/kas_service.dart';
import '../../widgets/formatters.dart';
import 'bendahara_kategori_screen.dart';
import 'bendahara_metode_screen.dart';
import 'bendahara_kas_keluar_screen.dart';

class BendaharaHomeScreen extends StatefulWidget {
  final UserModel user;
  final VoidCallback onNavigateToVerifikasi;
  final VoidCallback onNavigateToLaporan;
  final VoidCallback? onDataChanged;
  final int refreshTrigger;

  const BendaharaHomeScreen({
    super.key,
    required this.user,
    required this.onNavigateToVerifikasi,
    required this.onNavigateToLaporan,
    this.onDataChanged,
    this.refreshTrigger = 0,
  });

  @override
  State<BendaharaHomeScreen> createState() => _BendaharaHomeScreenState();
}

class _BendaharaHomeScreenState extends State<BendaharaHomeScreen> {
  final _kasService = KasService();

  DashboardModel? _dashboard;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  @override
  void didUpdateWidget(covariant BendaharaHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadDashboard(silent: _dashboard != null);
    }
  }

  Future<void> _loadDashboard({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final data = await _kasService.getDashboard();
      if (!mounted) return;
      setState(() {
        _dashboard = data;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDashboard,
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
                            const Icon(Icons.wifi_off_rounded, size: 50, color: AppTheme.error),
                            const SizedBox(height: 12),
                            Text(_errorMessage!, textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            ElevatedButton(onPressed: _loadDashboard, child: const Text('Muat Ulang')),
                          ],
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 850),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. Header Sapaan Bendahara
                              _buildHeader(),
                              const SizedBox(height: 16),

                              // 2. Banner Kuning Pending Transaksi
                              if ((_dashboard?.transaksiPending ?? 0) > 0) ...[
                                _buildPendingBanner(),
                                const SizedBox(height: 16),
                              ],

                              // 3. Kartu Hijau Utama Kas RT
                              _buildMainBalanceCard(),
                              const SizedBox(height: 24),

                              // 4. Grid Menu Pengurus Kas
                              const Text(
                                'Menu Pengurus Kas RT',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                              ),
                              const SizedBox(height: 12),
                              _buildGridMenu(),
                              const SizedBox(height: 26),

                              // 5. Grafik Arus Kas Bulanan (fl_chart)
                              const Text(
                                'Arus Kas Bulanan (Pemasukan vs Pengeluaran)',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                              ),
                              const SizedBox(height: 12),
                              _buildChartSection(),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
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
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'BENDAHARA KAS',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primary),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Rumah ${widget.user.noRumah}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.admin_panel_settings_rounded, color: AppTheme.primary),
        ),
      ],
    );
  }

  Widget _buildPendingBanner() {
    final count = _dashboard?.transaksiPending ?? 0;
    return InkWell(
      onTap: widget.onNavigateToVerifikasi,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7), // Kuning lembut
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFF59E0B),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.notifications_active_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count Pembayaran Warga Butuh Verifikasi',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Color(0xFF92400E),
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Ketuk untuk memeriksa & konfirmasi bukti transfer',
                    style: TextStyle(fontSize: 11, color: Color(0xFFB45309)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF92400E)),
          ],
        ),
      ),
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
                'TOTAL SALDO KAS AKTIF',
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
                child: Row(
                  children: [
                    const Icon(Icons.people_rounded, color: Colors.white, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      '${_dashboard?.totalWarga ?? 0} Warga Terdaftar',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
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
                          Text('Total Masuk', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
                          Text(
                            Formatters.rupiah(totalMasuk),
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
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
                          Text('Total Keluar', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
                          Text(
                            Formatters.rupiah(totalKeluar),
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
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

  Widget _buildGridMenu() {
    final menuItems = [
      {
        'title': 'Kategori Iuran',
        'subtitle': 'Atur tarif & jenis',
        'icon': Icons.category_rounded,
        'color': AppTheme.primary,
        'action': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BendaharaKategoriScreen())).then((_) {
          _loadDashboard(silent: true);
          widget.onDataChanged?.call();
        }),
      },
      {
        'title': 'Catat Kas Keluar',
        'subtitle': 'Pengeluaran RT',
        'icon': Icons.receipt_long_rounded,
        'color': AppTheme.error,
        'action': () => Navigator.push(context, MaterialPageRoute(builder: (_) => BendaharaKasKeluarScreen(user: widget.user))).then((_) {
          _loadDashboard(silent: true);
          widget.onDataChanged?.call();
        }),
      },
      {
        'title': 'Rekening & QRIS',
        'subtitle': 'Metode bayar RT',
        'icon': Icons.account_balance_rounded,
        'color': AppTheme.accent,
        'action': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BendaharaMetodeScreen())).then((_) {
          _loadDashboard(silent: true);
          widget.onDataChanged?.call();
        }),
      },
      {
        'title': 'Cetak Laporan',
        'subtitle': 'Export PDF resmi',
        'icon': Icons.picture_as_pdf_rounded,
        'color': const Color(0xFF0284C7),
        'action': widget.onNavigateToLaporan,
      },
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 580;
        final crossAxisCount = isWide ? 4 : 2;
        final childAspectRatio = isWide ? 1.45 : 1.35;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: menuItems.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: childAspectRatio,
          ),
          itemBuilder: (context, index) {
            final item = menuItems[index];
            final color = item['color'] as Color;

            return Card(
              elevation: 1.5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: InkWell(
                onTap: item['action'] as VoidCallback,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(item['icon'] as IconData, color: color, size: 22),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item['title'] as String,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppTheme.textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['subtitle'] as String,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildChartSection() {
    final list = _dashboard?.rekapitulasiBulanan ?? [];

    if (list.isEmpty) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          child: const Column(
            children: [
              Icon(Icons.bar_chart_rounded, size: 48, color: AppTheme.textMuted),
              SizedBox(height: 8),
              Text(
                'Belum ada transaksi mutasi kas tercatat untuk grafik bulanan.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    // Hitung maxY untuk scaling chart
    double maxY = 100000;
    for (final item in list) {
      if (item.pemasukan > maxY) maxY = item.pemasukan.toDouble();
      if (item.pengeluaran > maxY) maxY = item.pengeluaran.toDouble();
    }
    maxY = maxY * 1.25;

    final barGroups = <BarChartGroupData>[];
    for (int i = 0; i < list.length; i++) {
      final item = list[i];
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: item.pemasukan.toDouble(),
              color: AppTheme.accent,
              width: 10,
              borderRadius: BorderRadius.circular(4),
            ),
            BarChartRodData(
              toY: item.pengeluaran.toDouble(),
              color: AppTheme.error,
              width: 10,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      );
    }

    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            // Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 12, height: 12, decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 6),
                const Text('Pemasukan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(width: 18),
                Container(width: 12, height: 12, decoration: BoxDecoration(color: AppTheme.error, borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 6),
                const Text('Pengeluaran', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  barGroups: barGroups,
                  borderData: FlBorderData(show: false),
                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (val, meta) {
                          final idx = val.toInt();
                          if (idx >= 0 && idx < list.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                list[idx].bulan,
                                style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                              ),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (val, meta) {
                          if (val == 0) return const Text('0', style: TextStyle(fontSize: 9, color: AppTheme.textMuted));
                          if (val >= 1000000) {
                            return Text('${(val / 1000000).toStringAsFixed(1)}M', style: const TextStyle(fontSize: 9, color: AppTheme.textMuted));
                          }
                          if (val >= 1000) {
                            return Text('${(val / 1000).toInt()}k', style: const TextStyle(fontSize: 9, color: AppTheme.textMuted));
                          }
                          return Text(val.toInt().toString(), style: const TextStyle(fontSize: 9, color: AppTheme.textMuted));
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

