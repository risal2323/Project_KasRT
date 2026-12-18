class KasKeluarModel {
  final int id;
  final int? userId;
  final String keperluan;
  final int nominal;
  final String tanggal; // 'YYYY-MM-DD'
  final String? keterangan;
  final String? buktiNotaUrl;
  final String? namaBendahara;

  KasKeluarModel({
    required this.id,
    this.userId,
    required this.keperluan,
    required this.nominal,
    required this.tanggal,
    this.keterangan,
    this.buktiNotaUrl,
    this.namaBendahara,
  });

  factory KasKeluarModel.fromJson(Map<String, dynamic> json) {
    return KasKeluarModel(
      id: (json['id_kas_keluar'] ?? json['id']) as int,
      userId: (json['id_user'] ?? json['user_id']) as int?,
      keperluan: json['keperluan'] as String? ?? '',
      nominal: json['nominal'] as int? ?? 0,
      tanggal: json['tanggal'] as String? ?? '',
      keterangan: json['keterangan'] as String?,
      buktiNotaUrl: json['bukti_nota_url'] as String?,
      namaBendahara: json['nama_bendahara'] as String?,
    );
  }
}

