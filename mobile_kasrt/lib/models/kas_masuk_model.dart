class KasMasukModel {
  final int id;
  final int userId;
  final int kategoriId;
  final int metodeId;
  final String bulanTahun;
  final int nominal;
  final String buktiTransferUrl;
  final String status; // 'pending' | 'lunas' | 'ditolak'
  final String? catatan;
  final String? createdAt;

  // Data relasi / joined
  final String? userNamaKk;
  final String? userNoRumah;
  final String? userNoHp;
  final String? kategoriNamaIuran;
  final String? kategoriJenis;
  final String? metodeNamaBank;
  final String? metodeNomorRekening;
  final String? metodeAtasNama;

  KasMasukModel({
    required this.id,
    required this.userId,
    required this.kategoriId,
    required this.metodeId,
    required this.bulanTahun,
    required this.nominal,
    required this.buktiTransferUrl,
    required this.status,
    this.catatan,
    this.createdAt,
    this.userNamaKk,
    this.userNoRumah,
    this.userNoHp,
    this.kategoriNamaIuran,
    this.kategoriJenis,
    this.metodeNamaBank,
    this.metodeNomorRekening,
    this.metodeAtasNama,
  });

  factory KasMasukModel.fromJson(Map<String, dynamic> json) {
    return KasMasukModel(
      id: (json['id_kas_masuk'] ?? json['id']) as int,
      userId: (json['id_user'] ?? json['user_id']) as int,
      kategoriId: (json['id_kategori'] ?? json['kategori_id']) as int,
      metodeId: (json['id_metode'] ?? json['metode_id']) as int,
      bulanTahun: json['bulan_tahun'] as String? ?? '',
      nominal: json['nominal'] as int? ?? 0,
      buktiTransferUrl: json['bukti_transfer_url'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      catatan: json['catatan'] as String?,
      createdAt: json['created_at'] as String?,
      userNamaKk: json['user_nama_kk'] as String?,
      userNoRumah: json['user_no_rumah'] as String?,
      userNoHp: json['user_no_hp'] as String?,
      kategoriNamaIuran: json['kategori_nama_iuran'] as String?,
      kategoriJenis: json['kategori_jenis'] as String?,
      metodeNamaBank: json['metode_nama_bank'] as String?,
      metodeNomorRekening: json['metode_nomor_rekening'] as String?,
      metodeAtasNama: json['metode_atas_nama'] as String?,
    );
  }
}

