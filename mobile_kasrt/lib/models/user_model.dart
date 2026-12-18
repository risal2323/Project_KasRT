class UserModel {
  final int id;
  final String namaKk;
  final String noRumah;
  final String? noHp;
  final String email;
  final String role; // 'bendahara' atau 'warga'
  final String? statusHuni;

  UserModel({
    required this.id,
    required this.namaKk,
    required this.noRumah,
    this.noHp,
    required this.email,
    required this.role,
    this.statusHuni,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id_user'] ?? json['id']) as int,
      namaKk: json['nama_kk'] as String? ?? '',
      noRumah: json['no_rumah'] as String? ?? '',
      noHp: json['no_hp'] as String?,
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'warga',
      statusHuni: json['status_huni'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama_kk': namaKk,
      'no_rumah': noRumah,
      'no_hp': noHp,
      'email': email,
      'role': role,
      'status_huni': statusHuni,
    };
  }
}

