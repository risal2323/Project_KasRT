import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/kas_service.dart';
import '../auth/login_screen.dart';

class WargaAkunScreen extends StatefulWidget {
  final UserModel user;

  const WargaAkunScreen({super.key, required this.user});

  @override
  State<WargaAkunScreen> createState() => _WargaAkunScreenState();
}

class _WargaAkunScreenState extends State<WargaAkunScreen> {
  final _kasService = KasService();
  late UserModel _currentUser;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _refreshProfile();
  }

  Future<void> _refreshProfile() async {
    try {
      final updated = await _kasService.getUserProfile(widget.user.id);
      if (!mounted) return;
      setState(() {
        _currentUser = updated;
      });
      await AuthService().saveUserSession(updated);
    } catch (_) {
      // Jika offline, tetap gunakan data cache user awal
    }
  }

  void _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun KasRT?'),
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
      setState(() => _isLoading = true);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Akun Warga'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          child: Column(
            children: [
              // 1. Kartu Header Avatar & Nama
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primary, AppTheme.accent],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.person_rounded, size: 50, color: Colors.white),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _currentUser.namaKk,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Warga RT • No. Rumah: ${_currentUser.noRumah}',
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // 2. Kartu Rincian Data Diri
              Card(
                elevation: 1.5,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Column(
                    children: [
                      _buildProfileItem(
                        icon: Icons.badge_outlined,
                        label: 'Nama Kepala Keluarga',
                        value: _currentUser.namaKk,
                      ),
                      const Divider(height: 1, color: AppTheme.border),
                      _buildProfileItem(
                        icon: Icons.home_outlined,
                        label: 'Nomor Rumah',
                        value: _currentUser.noRumah,
                      ),
                      const Divider(height: 1, color: AppTheme.border),
                      _buildProfileItem(
                        icon: Icons.phone_outlined,
                        label: 'Nomor HP / WhatsApp',
                        value: _currentUser.noHp != null && _currentUser.noHp!.isNotEmpty
                            ? _currentUser.noHp!
                            : 'Belum diisi',
                      ),
                      const Divider(height: 1, color: AppTheme.border),
                      _buildProfileItem(
                        icon: Icons.email_outlined,
                        label: 'Alamat Email',
                        value: _currentUser.email,
                      ),
                      const Divider(height: 1, color: AppTheme.border),
                      _buildProfileItem(
                        icon: Icons.location_city_outlined,
                        label: 'Status Huni',
                        value: _currentUser.statusHuni ?? 'Tetap',
                      ),
                      const Divider(height: 1, color: AppTheme.border),
                      _buildProfileItem(
                        icon: Icons.security_outlined,
                        label: 'Hak Akses (Role)',
                        value: _currentUser.role.toUpperCase(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 3. Info Transparansi RT
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.shield_outlined, color: AppTheme.primary),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KasRT - Sistem Transparan',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textDark),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Seluruh catatan iuran dan pengeluaran dikelola secara terbuka demi kenyamanan warga bersama.',
                            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // 4. Tombol Merah Keluar (Logout)
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _handleLogout,
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Keluar dari Akun KasRT'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.error,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 1,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Versi Aplikasi 1.0.0 • KasRT Mobile',
                style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppTheme.accent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

