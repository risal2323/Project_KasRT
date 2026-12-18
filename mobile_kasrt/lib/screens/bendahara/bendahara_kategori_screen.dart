import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/kategori_model.dart';
import '../../services/kas_service.dart';
import '../../widgets/formatters.dart';

class BendaharaKategoriScreen extends StatefulWidget {
  const BendaharaKategoriScreen({super.key});

  @override
  State<BendaharaKategoriScreen> createState() => _BendaharaKategoriScreenState();
}

class _BendaharaKategoriScreenState extends State<BendaharaKategoriScreen> {
  final _kasService = KasService();
  List<KategoriModel> _kategoriList = [];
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
      final list = await _kasService.getKategori();
      if (!mounted) return;
      setState(() {
        _kategoriList = list;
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

  void _showFormDialog({KategoriModel? editItem}) {
    final formKey = GlobalKey<FormState>();
    final namaController = TextEditingController(text: editItem?.namaIuran ?? '');
    final nominalController = TextEditingController(text: editItem != null ? editItem.nominal.toString() : '');
    String jenis = editItem?.jenis ?? 'wajib_bulanan';
    bool isActive = editItem?.isActive ?? true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            editItem != null ? 'Edit Kategori Iuran' : 'Tambah Kategori Iuran',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Nama Iuran', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: namaController,
                    decoration: const InputDecoration(hintText: 'Contoh: Iuran Kebersihan & Keamanan'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Nama iuran wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),
                  const Text('Jenis Iuran', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: jenis,
                    decoration: const InputDecoration(),
                    items: const [
                      DropdownMenuItem(value: 'wajib_bulanan', child: Text('Wajib Bulanan')),
                      DropdownMenuItem(value: 'insidental', child: Text('Insidental / Sukarela')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() => jenis = val);
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text('Nominal Tarif (Rp)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: nominalController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'Contoh: 50000'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Nominal wajib diisi';
                      if (int.tryParse(v.trim()) == null) return 'Nominal harus angka';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Status Aktif', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      Switch(
                        value: isActive,
                        activeThumbColor: AppTheme.primary,
                        onChanged: (val) {
                          setModalState(() => isActive = val);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                minimumSize: const Size(90, 40),
              ),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(ctx);

                try {
                  final nominal = int.parse(nominalController.text.trim());
                  if (editItem != null) {
                    await _kasService.updateKategori(
                      editItem.id,
                      namaIuran: namaController.text.trim(),
                      jenis: jenis,
                      nominal: nominal,
                      isActive: isActive,
                    );
                  } else {
                    await _kasService.createKategori(
                      namaIuran: namaController.text.trim(),
                      jenis: jenis,
                      nominal: nominal,
                      isActive: isActive,
                    );
                  }
                  _loadData();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(editItem != null ? 'Kategori berhasil diperbarui' : 'Kategori berhasil ditambahkan'),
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

  void _confirmDelete(KategoriModel item) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Hapus'),
        content: Text('Apakah Anda yakin ingin menghapus kategori "${item.namaIuran}"?'),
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
        await _kasService.deleteKategori(item.id);
        _loadData();
        messenger.showSnackBar(
          const SnackBar(content: Text('Kategori berhasil dihapus'), backgroundColor: AppTheme.success),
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
        title: const Text('Kelola Kategori Iuran'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showFormDialog(),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Tambah Kategori', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                : _kategoriList.isEmpty
                    ? const Center(child: Text('Belum ada kategori iuran'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                        itemCount: _kategoriList.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = _kategoriList[index];
                          final isWajib = item.jenis == 'wajib_bulanan';

                          return Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isWajib
                                          ? AppTheme.primary.withValues(alpha: 0.1)
                                          : AppTheme.accent.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      isWajib ? Icons.calendar_month_rounded : Icons.volunteer_activism_rounded,
                                      color: isWajib ? AppTheme.primary : AppTheme.accent,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.namaIuran,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isWajib ? 'Iuran Wajib Bulanan' : 'Iuran Insidental',
                                          style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          Formatters.rupiah(item.nominal),
                                          style: const TextStyle(
                                            color: AppTheme.primary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
