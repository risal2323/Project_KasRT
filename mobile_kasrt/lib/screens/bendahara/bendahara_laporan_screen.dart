import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../config/app_theme.dart';
import '../../models/kas_masuk_model.dart';
import '../../models/kas_keluar_model.dart';
import '../../models/user_model.dart';
import '../../services/kas_service.dart';
import '../../widgets/formatters.dart';

class BendaharaLaporanScreen extends StatefulWidget {
  final UserModel user;
  final int refreshTrigger;

  const BendaharaLaporanScreen({
    super.key,
    required this.user,
    this.refreshTrigger = 0,
  });

  @override
  State<BendaharaLaporanScreen> createState() => _BendaharaLaporanScreenState();
}

class _BendaharaLaporanScreenState extends State<BendaharaLaporanScreen> {
  final _kasService = KasService();

  List<KasMasukModel> _pemasukanList = [];
  List<KasKeluarModel> _pengeluaranList = [];
  bool _isLoading = true;
  bool _isExporting = false;
  String? _errorMessage;

  // Filter Bulan & Tahun
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month; // 1-12, 0 = Semua Bulan

  final List<String> _monthNames = [
    'Semua Bulan',
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant BendaharaLaporanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadData(silent: _pemasukanList.isNotEmpty || _pengeluaranList.isNotEmpty);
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
        _kasService.getAllKasMasuk(status: 'lunas'),
        _kasService.getKasKeluar(),
      ]);

      if (!mounted) return;
      setState(() {
        _pemasukanList = results[0] as List<KasMasukModel>;
        _pengeluaranList = results[1] as List<KasKeluarModel>;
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

  // Filtered lists based on year and month
  List<KasMasukModel> get _filteredPemasukan {
    return _pemasukanList.where((k) {
      if (k.createdAt == null) return true;
      final date = DateTime.tryParse(k.createdAt!);
      if (date == null) return true;
      if (date.year != _selectedYear) return false;
      if (_selectedMonth != 0 && date.month != _selectedMonth) return false;
      return true;
    }).toList();
  }

  List<KasKeluarModel> get _filteredPengeluaran {
    return _pengeluaranList.where((k) {
      final date = DateTime.tryParse(k.tanggal);
      if (date == null) return true;
      if (date.year != _selectedYear) return false;
      if (_selectedMonth != 0 && date.month != _selectedMonth) return false;
      return true;
    }).toList();
  }

  int get _totalPemasukan {
    return _filteredPemasukan.fold(0, (sum, item) => sum + item.nominal);
  }

  int get _totalPengeluaran {
    return _filteredPengeluaran.fold(0, (sum, item) => sum + item.nominal);
  }

  int get _saldoBersih {
    return _totalPemasukan - _totalPengeluaran;
  }

  Future<void> _exportPdf() async {
    setState(() {
      _isExporting = true;
    });

    try {
      final pdf = pw.Document(
        theme: pw.ThemeData.withFont(
          base: pw.Font.helvetica(),
          bold: pw.Font.helveticaBold(),
        ),
      );

      final periodeText = _selectedMonth == 0
          ? 'Tahun $_selectedYear'
          : '${_monthNames[_selectedMonth]} $_selectedYear';
      final currentDate = DateFormat('dd MMMM yyyy').format(DateTime.now());

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return [
              // KOP SURAT
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'PENGURUS RUKUN TETANGGA (RT)',
                      style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'LAPORAN KEUANGAN & PEMBUKUAN KAS WARGA RT',
                      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      'Periode: $periodeText',
                      style: const pw.TextStyle(fontSize: 11),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Divider(thickness: 1.5),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),

              // RINGKASAN SALDO
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Total Pemasukan:', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                        pw.Text(Formatters.rupiah(_totalPemasukan), style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.green800)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Total Pengeluaran:', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                        pw.Text(Formatters.rupiah(_totalPengeluaran), style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.red800)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Saldo Kas Periode:', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                        pw.Text(Formatters.rupiah(_saldoBersih), style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 18),

              // TABEL PEMASUKAN
              pw.Text(
                'A. RINCIAN PEMASUKAN KAS (IURAN LUNAS)',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 6),
              if (_filteredPemasukan.isEmpty)
                pw.Text('Tidak ada pemasukan tercatat pada periode ini.', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600))
              else
                pw.TableHelper.fromTextArray(
                  headers: ['No', 'Tanggal', 'Nama Warga', 'Rumah', 'Jenis Iuran', 'Nominal'],
                  data: List<List<dynamic>>.generate(_filteredPemasukan.length, (index) {
                    final item = _filteredPemasukan[index];
                    return [
                      (index + 1).toString(),
                      Formatters.tanggal(item.createdAt),
                      item.userNamaKk ?? '-',
                      item.userNoRumah ?? '-',
                      item.kategoriNamaIuran ?? 'Iuran',
                      Formatters.rupiah(item.nominal),
                    ];
                  }),
                  headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                  cellStyle: const pw.TextStyle(fontSize: 8.5),
                  headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  cellAlignment: pw.Alignment.centerLeft,
                  cellAlignments: {5: pw.Alignment.centerRight},
                ),
              pw.SizedBox(height: 18),

              // TABEL PENGELUARAN
              pw.Text(
                'B. RINCIAN PENGELUARAN KAS RT',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 6),
              if (_filteredPengeluaran.isEmpty)
                pw.Text('Tidak ada pengeluaran tercatat pada periode ini.', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600))
              else
                pw.TableHelper.fromTextArray(
                  headers: ['No', 'Tanggal', 'Keperluan Pengeluaran', 'Keterangan', 'Nominal'],
                  data: List<List<dynamic>>.generate(_filteredPengeluaran.length, (index) {
                    final item = _filteredPengeluaran[index];
                    return [
                      (index + 1).toString(),
                      Formatters.tanggal(item.tanggal),
                      item.keperluan,
                      item.keterangan ?? '-',
                      Formatters.rupiah(item.nominal),
                    ];
                  }),
                  headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                  cellStyle: const pw.TextStyle(fontSize: 8.5),
                  headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  cellAlignment: pw.Alignment.centerLeft,
                  cellAlignments: {4: pw.Alignment.centerRight},
                ),
              pw.SizedBox(height: 28),

              // TANDA TANGAN
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text('Dicetak pada: $currentDate', style: const pw.TextStyle(fontSize: 9)),
                      pw.SizedBox(height: 6),
                      pw.Text('Bendahara RT,', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 40),
                      pw.Text(widget.user.namaKk, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, decoration: pw.TextDecoration.underline)),
                      pw.Text('Rumah No. ${widget.user.noRumah}', style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                ],
              ),
            ];
          },
        ),
      );

      final bytes = await pdf.save();
      final filename = 'Laporan_KasRT_${_selectedMonth == 0 ? "Semua" : _selectedMonth}_$_selectedYear.pdf';

      await Printing.sharePdf(
        bytes: bytes,
        filename: filename,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuat file PDF: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Keuangan Kas RT'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filter Bar (Bulan & Tahun)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.white,
              child: Row(
                children: [
                  // Dropdown Bulan
                  Expanded(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _selectedMonth,
                          isExpanded: true,
                          items: List.generate(_monthNames.length, (idx) {
                            return DropdownMenuItem(
                              value: idx,
                              child: Text(_monthNames[idx], style: const TextStyle(fontSize: 13)),
                            );
                          }),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedMonth = val);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Dropdown Tahun
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _selectedYear,
                          isExpanded: true,
                          items: [2024, 2025, 2026, 2027].map((year) {
                            return DropdownMenuItem(
                              value: year,
                              child: Text(year.toString(), style: const TextStyle(fontSize: 13)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedYear = val);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.border),

            // Ringkasan Periode & Tombol Export PDF
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadData,
                color: AppTheme.primary,
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
                    : _errorMessage != null
                        ? Center(child: Text(_errorMessage!))
                        : SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Kartu Ringkasan
                                Container(
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [AppTheme.primary, AppTheme.accent],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'RINGKASAN SALDO PERIODE INI',
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.8),
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        Formatters.rupiah(_saldoBersih),
                                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 14),
                                      const Divider(color: Colors.white24, height: 1),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('Pemasukan', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
                                                Text(Formatters.rupiah(_totalPemasukan), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('Pengeluaran', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
                                                Text(Formatters.rupiah(_totalPengeluaran), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Tombol Export PDF Utama
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0284C7),
                                    minimumSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: _isExporting ? null : _exportPdf,
                                  icon: _isExporting
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : const Icon(Icons.picture_as_pdf_rounded, size: 20),
                                  label: Text(
                                    _isExporting ? 'Memproses PDF...' : 'Export Laporan PDF Resmi',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Tab Pemasukan & Pengeluaran
                                const Text(
                                  'Daftar Transaksi Periode Terpilih',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textDark),
                                ),
                                const SizedBox(height: 12),

                                // List Pemasukan
                                const Text('Pemasukan Iuran (Lunas):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primary)),
                                const SizedBox(height: 8),
                                if (_filteredPemasukan.isEmpty)
                                  const Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(14),
                                      child: Center(child: Text('Tidak ada pemasukan pada periode ini', style: TextStyle(color: AppTheme.textMuted, fontSize: 12))),
                                    ),
                                  )
                                else
                                  ..._filteredPemasukan.map((item) => Card(
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        child: ListTile(
                                          title: Text(item.userNamaKk ?? 'Warga', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                          subtitle: Text('${item.kategoriNamaIuran ?? "Iuran"} • Rumah ${item.userNoRumah ?? "-"}', style: const TextStyle(fontSize: 12)),
                                          trailing: Text(
                                            '+ ${Formatters.rupiah(item.nominal)}',
                                            style: const TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                      )),

                                const SizedBox(height: 20),

                                // List Pengeluaran
                                const Text('Pengeluaran Kas:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.error)),
                                const SizedBox(height: 8),
                                if (_filteredPengeluaran.isEmpty)
                                  const Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(14),
                                      child: Center(child: Text('Tidak ada pengeluaran pada periode ini', style: TextStyle(color: AppTheme.textMuted, fontSize: 12))),
                                    ),
                                  )
                                else
                                  ..._filteredPengeluaran.map((item) => Card(
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        child: ListTile(
                                          title: Text(item.keperluan, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                          subtitle: Text(Formatters.tanggal(item.tanggal), style: const TextStyle(fontSize: 12)),
                                          trailing: Text(
                                            '- ${Formatters.rupiah(item.nominal)}',
                                            style: const TextStyle(color: AppTheme.error, fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ),
                                      )),
                                const SizedBox(height: 30),
                              ],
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

