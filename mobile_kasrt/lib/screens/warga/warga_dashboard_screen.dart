import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/user_model.dart';
import 'warga_home_screen.dart';
import 'warga_bayar_screen.dart';
import 'warga_riwayat_screen.dart';
import 'warga_akun_screen.dart';

/// Kerangka navigasi utama untuk role Warga (4 tab: Beranda, Bayar Iuran, Riwayat, Akun).
class WargaDashboardScreen extends StatefulWidget {
  final UserModel user;

  const WargaDashboardScreen({super.key, required this.user});

  @override
  State<WargaDashboardScreen> createState() => _WargaDashboardScreenState();
}

class _WargaDashboardScreenState extends State<WargaDashboardScreen> {
  // Indeks tab yang sedang aktif (0: Beranda, 1: Bayar Iuran, 2: Riwayat, 3: Akun)
  int _currentIndex = 0;
  // Counter pemicu auto-refresh tiap tab setiap kali berpindah atau selesai transaksi
  final List<int> _tabRefreshCounts = [0, 0, 0, 0];

  /// Berpindah tab sekaligus memicu refresh data pada tab tujuan.
  /// Jika [refreshOthers] bernilai true (misal setelah bayar iuran), Beranda & Riwayat ikut diperbarui.
  void _switchTab(int index, {bool refreshOthers = false}) {
    setState(() {
      _currentIndex = index;
      _tabRefreshCounts[index]++;
      if (refreshOthers) {
        _tabRefreshCounts[0]++;
        _tabRefreshCounts[2]++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      WargaHomeScreen(
        user: widget.user,
        onNavigateToBayar: () => _switchTab(1),
        refreshTrigger: _tabRefreshCounts[0],
      ),
      WargaBayarScreen(
        user: widget.user,
        onSuccessPayment: () => _switchTab(2, refreshOthers: true),
        refreshTrigger: _tabRefreshCounts[1],
      ),
      WargaRiwayatScreen(
        user: widget.user,
        refreshTrigger: _tabRefreshCounts[2],
      ),
      WargaAkunScreen(
        user: widget.user,
      ),
    ];

    return Scaffold(
      // IndexedStack menjaga state tiap tab tetap hidup agar tidak reload dari nol saat berpindah tab
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _switchTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppTheme.primary,
          unselectedItemColor: AppTheme.textMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 11),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.payment_outlined),
              activeIcon: Icon(Icons.payment_rounded),
              label: 'Bayar Iuran',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long_rounded),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }
}
