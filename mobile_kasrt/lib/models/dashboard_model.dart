class RekapitulasiBulananModel {
  final String bulan;
  final int pemasukan;
  final int pengeluaran;

  RekapitulasiBulananModel({
    required this.bulan,
    required this.pemasukan,
    required this.pengeluaran,
  });

  factory RekapitulasiBulananModel.fromJson(Map<String, dynamic> json) {
    return RekapitulasiBulananModel(
      bulan: json['bulan'] as String? ?? '',
      pemasukan: json['pemasukan'] as int? ?? 0,
      pengeluaran: json['pengeluaran'] as int? ?? 0,
    );
  }
}

class DashboardModel {
  final int totalPemasukan;
  final int totalPengeluaran;
  final int saldoAkhir;
  final int totalWarga;
  final int transaksiPending;
  final int transaksiLunas;
  final int transaksiDitolak;
  final List<RekapitulasiBulananModel> rekapitulasiBulanan;

  DashboardModel({
    required this.totalPemasukan,
    required this.totalPengeluaran,
    required this.saldoAkhir,
    required this.totalWarga,
    required this.transaksiPending,
    required this.transaksiLunas,
    required this.transaksiDitolak,
    required this.rekapitulasiBulanan,
  });

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    return DashboardModel(
      totalPemasukan: json['total_pemasukan'] as int? ?? 0,
      totalPengeluaran: json['total_pengeluaran'] as int? ?? 0,
      saldoAkhir: json['saldo_akhir'] as int? ?? 0,
      totalWarga: json['total_warga'] as int? ?? 0,
      transaksiPending: json['transaksi_pending'] as int? ?? 0,
      transaksiLunas: json['transaksi_lunas'] as int? ?? 0,
      transaksiDitolak: json['transaksi_ditolak'] as int? ?? 0,
      rekapitulasiBulanan: (json['rekapitulasi_bulanan'] as List<dynamic>? ?? [])
          .map((e) => RekapitulasiBulananModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

