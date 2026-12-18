class MetodeModel {
  final int id;
  final String namaBankEwallet;
  final String nomorRekening;
  final String atasNama;
  final String? qrisImageUrl;

  MetodeModel({
    required this.id,
    required this.namaBankEwallet,
    required this.nomorRekening,
    required this.atasNama,
    this.qrisImageUrl,
  });

  factory MetodeModel.fromJson(Map<String, dynamic> json) {
    return MetodeModel(
      id: (json['id_metode'] ?? json['id']) as int,
      namaBankEwallet: json['nama_bank_ewallet'] as String? ?? '',
      nomorRekening: json['nomor_rekening'] as String? ?? '',
      atasNama: json['atas_nama'] as String? ?? '',
      qrisImageUrl: json['qris_image_url'] as String?,
    );
  }
}

