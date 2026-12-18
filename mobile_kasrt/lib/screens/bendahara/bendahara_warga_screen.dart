import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/kategori_model.dart';
import '../../models/kas_masuk_model.dart';
import '../../models/user_model.dart';
import '../../services/kas_service.dart';

class BendaharaWargaScreen extends StatefulWidget {
  final int refreshTrigger;

  const BendaharaWargaScreen({
    super.key,
    this.refreshTrigger = 0,
  });

  @override
  State<BendaharaWargaScreen> createState() => _BendaharaWargaScreenState();
}

class _BendaharaWargaScreenState extends State<BendaharaWargaScreen> {
  final _kasService = KasService();
  final _searchController = TextEditingController();

  List<UserModel> _allUsers = [];
  List<KasMasukModel> _allKasMasuk = [];
  List<KategoriModel> _kategoriWajibList = [];
  KategoriModel? _selectedKategori;

  bool _isLoading = true;
  String? _errorMessage;
  String _searchKeyword = '';

  // Filter Bulan & Tahun
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  // Filter Chip Status: 'semua', 'belum_bayar', 'sudah_bayar'
  String _statusFilter = 'semua';

  static const List<String> _monthNames = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  String get _currentPeriodeText => '${_monthNames[_selectedMonth - 1]} $_selectedYear';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant BendaharaWargaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadData(silent: _allUsers.isNotEmpty);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
        _kasService.getAllUsers(),
        _kasService.getAllKasMasuk(),
        _kasService.getKategori(),
      ]);

      if (!mounted) return;

      final users = results[0] as List<UserModel>;
      final kasMasuk = results[1] as List<KasMasukModel>;
      final kategoriList = results[2] as List<KategoriModel>;
      final kategoriWajib = kategoriList.where((k) => k.jenis == 'wajib_bulanan' && k.isActive).toList();

      setState(() {
        _allUsers = users;
        _allKasMasuk = kasMasuk;
        _kategoriWajibList = kategoriWajib;
        if (kategoriWajib.isEmpty) {
          _selectedKategori = null;
        } else if (_selectedKategori == null || !kategoriWajib.any((k) => k.id == _selectedKategori!.id)) {
          _selectedKategori = kategoriWajib.first;
        }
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

  /// Menentukan status pembayaran iuran warga pada periode & kategori terpilih
  /// Mengembalikan Map {'status': 'lunas'|'pending'|'belum_bayar', 'transaksi': KasMasukModel?}
  Map<String, dynamic> _getWargaPaymentStatus(UserModel user) {
    if (user.role.toLowerCase() != 'warga') {
      return {'status': 'none', 'transaksi': null};
    }

    final periodeLower = _currentPeriodeText.toLowerCase().trim();

    final userTx = _allKasMasuk.where((km) {
      if (km.userId != user.id) return false;
      if (_selectedKategori != null && km.kategoriId != _selectedKategori!.id) {
        return false;
      }

      final bulanTahunLower = km.bulanTahun.toLowerCase().trim();
      if (bulanTahunLower == periodeLower) return true;

      if (km.createdAt != null) {
        final dt = DateTime.tryParse(km.createdAt!);
        if (dt != null && dt.year == _selectedYear && dt.month == _selectedMonth) {
          return true;
        }
      }
      return false;
    }).toList();

    // Prioritaskan 'lunas', lalu 'pending'
    final lunas = userTx.where((k) => k.status == 'lunas').firstOrNull;
    if (lunas != null) {
      return {'status': 'lunas', 'transaksi': lunas};
    }

    final pending = userTx.where((k) => k.status == 'pending').firstOrNull;
    if (pending != null) {
      return {'status': 'pending', 'transaksi': pending};
    }

    return {'status': 'belum_bayar', 'transaksi': null};
  }

  List<UserModel> get _filteredUsers {
    var list = _allUsers;

    // Filter Status Bayar
    if (_statusFilter != 'semua') {
      list = list.where((u) {
        if (u.role.toLowerCase() != 'warga') return false;
        final st = _getWargaPaymentStatus(u)['status'];
        if (_statusFilter == 'sudah_bayar') {
          return st == 'lunas';
        } else if (_statusFilter == 'belum_bayar') {
          return st == 'belum_bayar';
        }
        return true;
      }).toList();
    }

    // Filter Kata Kunci Pencarian
    if (_searchKeyword.isNotEmpty) {
      final q = _searchKeyword.toLowerCase();
      list = list.where((u) {
        return u.namaKk.toLowerCase().contains(q) ||
            u.noRumah.toLowerCase().contains(q) ||
            u.email.toLowerCase().contains(q);
      }).toList();
    }

    return list;
  }

  // Hitung jumlah warga warga (role == 'warga') yang sudah vs belum bayar
  int get _countSudahBayar {
    return _allUsers.where((u) {
      if (u.role.toLowerCase() != 'warga') return false;
      return _getWargaPaymentStatus(u)['status'] == 'lunas';
    }).length;
  }

  int get _countBelumBayar {
    return _allUsers.where((u) {
      if (u.role.toLowerCase() != 'warga') return false;
      return _getWargaPaymentStatus(u)['status'] == 'belum_bayar';
    }).length;
  }

  int get _countTotalWarga {
    return _allUsers.where((u) => u.role.toLowerCase() == 'warga').length;
  }

  void _showFormDialog({UserModel? editItem}) {
    final formKey = GlobalKey<FormState>();
    final namaController = TextEditingController(text: editItem?.namaKk ?? '');
    final noRumahController = TextEditingController(text: editItem?.noRumah ?? '');
    final noHpController = TextEditingController(text: editItem?.noHp ?? '');
    final emailController = TextEditingController(text: editItem?.email ?? '');
    final passwordController = TextEditingController();
    String role = editItem?.role ?? 'warga';
    String statusHuni = editItem?.statusHuni ?? 'Tetap';
    bool obscurePassword = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            editItem != null ? 'Edit Data Warga' : 'Tambah Warga Baru',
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
                    const Text('Nama Kepala Keluarga', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: namaController,
                      decoration: const InputDecoration(hintText: 'Contoh: Bpk. Joko Widodo'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Nama wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('No. Rumah', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: noRumahController,
                                decoration: const InputDecoration(hintText: 'Contoh: B-07'),
                                validator: (v) => v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Status Huni', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                initialValue: statusHuni,
                                items: const [
                                  DropdownMenuItem(value: 'Tetap', child: Text('Tetap')),
                                  DropdownMenuItem(value: 'Kontrak', child: Text('Kontrak')),
                                ],
                                onChanged: (val) {
                                  if (val != null) setModalState(() => statusHuni = val);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('Nomor HP / WA', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: noHpController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(hintText: 'Contoh: 081234567890'),
                    ),
                    const SizedBox(height: 14),
                    const Text('Email Warga', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(hintText: 'Contoh: warga@kasrt.com'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Email wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      editItem != null ? 'Kata Sandi Baru (Kosongkan jika tidak diubah)' : 'Kata Sandi',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      decoration: InputDecoration(
                        hintText: 'Minimal 6 karakter',
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                            color: AppTheme.textMuted,
                          ),
                          onPressed: () {
                            setModalState(() {
                              obscurePassword = !obscurePassword;
                            });
                          },
                        ),
                      ),
                      validator: (v) {
                        if (editItem == null && (v == null || v.isEmpty)) {
                          return 'Kata sandi wajib diisi untuk warga baru';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text('Peran / Role', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      items: const [
                        DropdownMenuItem(value: 'warga', child: Text('Warga')),
                        DropdownMenuItem(value: 'bendahara', child: Text('Bendahara')),
                      ],
                      onChanged: (val) {
                        if (val != null) setModalState(() => role = val);
                      },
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
                    await _kasService.updateUser(
                      editItem.id,
                      namaKk: namaController.text.trim(),
                      noRumah: noRumahController.text.trim(),
                      noHp: noHpController.text.trim(),
                      email: emailController.text.trim(),
                      password: passwordController.text.isNotEmpty ? passwordController.text : null,
                      role: role,
                      statusHuni: statusHuni,
                    );
                  } else {
                    await _kasService.createUser(
                      namaKk: namaController.text.trim(),
                      noRumah: noRumahController.text.trim(),
                      noHp: noHpController.text.trim(),
                      email: emailController.text.trim(),
                      password: passwordController.text,
                      role: role,
                      statusHuni: statusHuni,
                    );
                  }
                  _loadData();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(editItem != null ? 'Data warga berhasil diperbarui' : 'Warga baru berhasil ditambahkan'),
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

  void _confirmDelete(UserModel user) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Hapus Warga'),
        content: Text('Hapus data warga "${user.namaKk}" (${user.noRumah}) beserta catatan terkait?'),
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
        await _kasService.deleteUser(user.id);
        _loadData();
        messenger.showSnackBar(
          const SnackBar(content: Text('Data warga berhasil dihapus'), backgroundColor: AppTheme.success),
        );
      } catch (e) {
        messenger.showSnackBar(
          SnackBar(content: Text('Gagal menghapus warga: $e'), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  Widget _buildStatusBadge(String status) {
    if (status == 'lunas') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppTheme.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.success.withValues(alpha: 0.3)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, size: 12, color: AppTheme.success),
            SizedBox(width: 4),
            Text(
              'Sudah Bayar',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.success),
            ),
          ],
        ),
      );
    } else if (status == 'pending') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.hourglass_top_rounded, size: 12, color: Colors.orange.shade800),
            const SizedBox(width: 4),
            Text(
              'Menunggu Verifikasi',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.orange.shade900),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppTheme.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cancel_rounded, size: 12, color: AppTheme.error),
            SizedBox(width: 4),
            Text(
              'Belum Bayar',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.error),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Data Warga RT'),
        automaticallyImplyLeading: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showFormDialog(),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
        label: const Text('Tambah Warga', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Filter Periode Bulan & Tahun + Kategori Iuran
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Dropdown Bulan
                      Expanded(
                        flex: 3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: _selectedMonth,
                              isExpanded: true,
                              items: List.generate(_monthNames.length, (idx) {
                                return DropdownMenuItem(
                                  value: idx + 1,
                                  child: Text(_monthNames[idx], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                );
                              }),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedMonth = val);
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Dropdown Tahun
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: _selectedYear,
                              isExpanded: true,
                              items: [2024, 2025, 2026, 2027].map((year) {
                                return DropdownMenuItem(
                                  value: year,
                                  child: Text(year.toString(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedYear = val);
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Filter Kategori (jika ada lebih dari 1)
                      if (_kategoriWajibList.isNotEmpty)
                        Expanded(
                          flex: 3,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<KategoriModel>(
                                value: _selectedKategori,
                                isExpanded: true,
                                items: _kategoriWajibList.map((kat) {
                                  return DropdownMenuItem(
                                    value: kat,
                                    child: Text(kat.namaIuran, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedKategori = val);
                                },
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // 2. Kartu Ringkasan & Filter Chips Cepat
                  Row(
                    children: [
                      // Chip Filter: Semua
                      ChoiceChip(
                        label: Text('Semua ($_countTotalWarga)'),
                        selected: _statusFilter == 'semua',
                        onSelected: (sel) {
                          if (sel) setState(() => _statusFilter = 'semua');
                        },
                        selectedColor: AppTheme.primary.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _statusFilter == 'semua' ? AppTheme.primary : AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Chip Filter: Belum Bayar
                      ChoiceChip(
                        avatar: const Icon(Icons.cancel_rounded, size: 16, color: AppTheme.error),
                        label: Text('Belum Bayar ($_countBelumBayar)'),
                        selected: _statusFilter == 'belum_bayar',
                        onSelected: (sel) {
                          if (sel) setState(() => _statusFilter = 'belum_bayar');
                        },
                        selectedColor: AppTheme.error.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _statusFilter == 'belum_bayar' ? AppTheme.error : AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Chip Filter: Sudah Bayar
                      ChoiceChip(
                        avatar: const Icon(Icons.check_circle_rounded, size: 16, color: AppTheme.success),
                        label: Text('Sudah Bayar ($_countSudahBayar)'),
                        selected: _statusFilter == 'sudah_bayar',
                        onSelected: (sel) {
                          if (sel) setState(() => _statusFilter = 'sudah_bayar');
                        },
                        selectedColor: AppTheme.success.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _statusFilter == 'sudah_bayar' ? AppTheme.success : AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.border),

            // 3. Search Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.white,
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cari nama warga, nomor rumah, atau email...',
                  prefixIcon: const Icon(Icons.search, color: AppTheme.accent),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  suffixIcon: _searchKeyword.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchKeyword = '');
                          },
                        )
                      : null,
                ),
                onChanged: (val) {
                  setState(() => _searchKeyword = val.trim());
                },
              ),
            ),
            const Divider(height: 1, color: AppTheme.border),

            // 4. Daftar Warga dengan Badge Status Pembayaran
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadData,
                color: AppTheme.primary,
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
                    : _errorMessage != null
                        ? Center(child: Text(_errorMessage!))
                        : _filteredUsers.isEmpty
                            ? const Center(child: Text('Data warga tidak ditemukan'))
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                                itemCount: _filteredUsers.length,
                                separatorBuilder: (context, index) => const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final user = _filteredUsers[index];
                                  final isBendahara = user.role.toLowerCase() == 'bendahara';
                                  final paymentInfo = _getWargaPaymentStatus(user);
                                  final paymentStatus = paymentInfo['status'] as String;

                                  return Card(
                                    elevation: 1,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              color: isBendahara
                                                  ? AppTheme.primary.withValues(alpha: 0.12)
                                                  : AppTheme.accent.withValues(alpha: 0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              isBendahara ? Icons.admin_panel_settings_rounded : Icons.person_rounded,
                                              color: isBendahara ? AppTheme.primary : AppTheme.accent,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        user.namaKk,
                                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    if (isBendahara)
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                        decoration: BoxDecoration(
                                                          color: AppTheme.primary.withValues(alpha: 0.1),
                                                          borderRadius: BorderRadius.circular(6),
                                                        ),
                                                        child: const Text(
                                                          'BENDAHARA',
                                                          style: TextStyle(
                                                            fontSize: 10,
                                                            fontWeight: FontWeight.bold,
                                                            color: AppTheme.primary,
                                                          ),
                                                        ),
                                                      )
                                                    else
                                                      _buildStatusBadge(paymentStatus),
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  'Rumah: ${user.noRumah} • Huni: ${user.statusHuni ?? "Tetap"}',
                                                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                                ),
                                                Text(
                                                  'HP: ${user.noHp ?? "-"} • ${user.email}',
                                                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.edit_outlined, color: AppTheme.primary, size: 20),
                                            tooltip: 'Edit',
                                            onPressed: () => _showFormDialog(editItem: user),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline, color: AppTheme.error, size: 20),
                                            tooltip: 'Hapus',
                                            onPressed: () => _confirmDelete(user),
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
