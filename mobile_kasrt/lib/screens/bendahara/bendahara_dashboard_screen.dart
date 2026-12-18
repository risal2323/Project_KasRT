import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import 'bendahara_home_screen.dart';
import 'bendahara_verifikasi_screen.dart';
import 'bendahara_laporan_screen.dart';
import 'bendahara_warga_screen.dart';

class BendaharaDashboardScreen extends StatefulWidget {
  final UserModel user;

  const BendaharaDashboardScreen({super.key, required this.user});

  @override
  State<BendaharaDashboardScreen> createState() => _BendaharaDashboardScreenState();
}

class _BendaharaDashboardScreenState extends State<BendaharaDashboardScreen> {
  int _currentIndex = 0;
  final List<int> _tabRefreshCounts = [0, 0, 0, 0];

  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
      _tabRefreshCounts[index]++;
    });
  }

  void _refreshAllTabs() {
    setState(() {
      for (int i = 0; i < _tabRefreshCounts.length; i++) {
        _tabRefreshCounts[i]++;
      }
    });
  }

  void _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun Bendahara?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              minimumSize: const Size(90, 42),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService().logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      BendaharaHomeScreen(
        user: widget.user,
        onNavigateToVerifikasi: () => _switchTab(1),
        onNavigateToLaporan: () => _switchTab(2),
        onDataChanged: _refreshAllTabs,
        refreshTrigger: _tabRefreshCounts[0],
      ),
      BendaharaVerifikasiScreen(
        onDataChanged: _refreshAllTabs,
        refreshTrigger: _tabRefreshCounts[1],
      ),
      BendaharaLaporanScreen(
        user: widget.user,
        refreshTrigger: _tabRefreshCounts[2],
      ),
      BendaharaWargaScreen(
        refreshTrigger: _tabRefreshCounts[3],
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('KasRT Bendahara'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Keluar',
            onPressed: _handleLogout,
          ),
        ],
      ),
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
              icon: Icon(Icons.account_balance_wallet_outlined),
              activeIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Buku Kas',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.verified_outlined),
              activeIcon: Icon(Icons.verified_rounded),
              label: 'Verifikasi',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.insert_chart_outlined),
              activeIcon: Icon(Icons.insert_chart_rounded),
              label: 'Laporan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.group_outlined),
              activeIcon: Icon(Icons.group_rounded),
              label: 'Data Warga',
            ),
          ],
        ),
      ),
    );
  }
}
