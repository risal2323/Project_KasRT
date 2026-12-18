class KategoriModel {
  final int id;
  final String namaIuran;
  final String jenis; // 'wajib_bulanan' | 'insidental'
  final int nominal;
  final bool isActive;

  KategoriModel({
    required this.id,
    required this.namaIuran,
    required this.jenis,
    required this.nominal,
    required this.isActive,
  });

  factory KategoriModel.fromJson(Map<String, dynamic> json) {
    return KategoriModel(
      id: (json['id_kategori'] ?? json['id']) as int,
      namaIuran: json['nama_iuran'] as String? ?? '',
      jenis: json['jenis'] as String? ?? 'wajib_bulanan',
      nominal: json['nominal'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is KategoriModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}