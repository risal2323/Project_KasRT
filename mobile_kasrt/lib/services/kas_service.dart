import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../models/dashboard_model.dart';
import '../models/kategori_model.dart';
import '../models/metode_model.dart';
import '../models/kas_masuk_model.dart';
import '../models/kas_keluar_model.dart';
import '../models/user_model.dart';

class KasService {
  final Dio _dio = ApiClient().dio;

  // =========================================================================
  // DASHBOARD
  // =========================================================================
  Future<DashboardModel> getDashboard() async {
    try {
      final response = await _dio.get(ApiConfig.dashboardEndpoint);
      return DashboardModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // =========================================================================
  // KAS MASUK (PEMBAYARAN IURAN)
  // =========================================================================
  Future<List<KasMasukModel>> getAllKasMasuk({String? status, String? bulanTahun}) async {
    try {
      final Map<String, dynamic> params = {};
      if (status != null && status.isNotEmpty && status != 'Semua') {
        params['status'] = status;
      }
      if (bulanTahun != null && bulanTahun.isNotEmpty) {
        params['bulan_tahun'] = bulanTahun;
      }
      final response = await _dio.get(ApiConfig.kasMasukEndpoint, queryParameters: params);
      final list = response.data as List<dynamic>;
      return list.map((e) => KasMasukModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<List<KasMasukModel>> getKasMasukByUser(int userId, {String? status}) async {
    try {
      final Map<String, dynamic> queryParams = {'user_id': userId};
      if (status != null && status.isNotEmpty && status != 'Semua') {
        queryParams['status'] = status;
      }
      final response = await _dio.get(
        ApiConfig.kasMasukEndpoint,
        queryParameters: queryParams,
      );
      final list = response.data as List<dynamic>;
      return list.map((e) => KasMasukModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Mengirim pembayaran iuran baru dengan upload bukti transfer (web-compatible)
  Future<KasMasukModel> submitKasMasuk({
    required int userId,
    required int kategoriId,
    required int metodeId,
    required String bulanTahun,
    required int nominal,
    required Uint8List buktiTransferBytes,
    required String buktiFileName,
    String? catatan,
  }) async {
    try {
      final Map<String, dynamic> map = {
        'user_id': userId,
        'kategori_id': kategoriId,
        'metode_id': metodeId,
        'bulan_tahun': bulanTahun,
        'nominal': nominal,
      };
      if (catatan != null && catatan.trim().isNotEmpty) {
        map['catatan'] = catatan.trim();
      }
      map['bukti_transfer'] = MultipartFile.fromBytes(
        buktiTransferBytes,
        filename: buktiFileName,
      );
      final formData = FormData.fromMap(map);

      final response = await _dio.post(
        ApiConfig.kasMasukEndpoint,
        data: formData,
      );

      return KasMasukModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Verifikasi kas masuk oleh bendahara ('lunas' atau 'ditolak')
  Future<KasMasukModel> verifikasiKasMasuk(
    int kasMasukId, {
    required String status,
    String? catatan,
  }) async {
    try {
      final Map<String, dynamic> data = {'status': status};
      if (catatan != null) data['catatan'] = catatan;
      final response = await _dio.put(
        '${ApiConfig.kasMasukEndpoint}/$kasMasukId/verifikasi',
        data: data,
      );
      return KasMasukModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // =========================================================================
  // KAS KELUAR (PENGELUARAN RT)
  // =========================================================================
  Future<List<KasKeluarModel>> getKasKeluar() async {
    try {
      final response = await _dio.get(ApiConfig.kasKeluarEndpoint);
      final list = response.data as List<dynamic>;
      return list.map((e) => KasKeluarModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Tambah pengeluaran kas keluar baru (web-compatible)
  Future<KasKeluarModel> createKasKeluar({
    required String keperluan,
    required int nominal,
    required String tanggal,
    String? keterangan,
    int? userId,
    Uint8List? buktiNotaBytes,
    String? buktiNotaFileName,
  }) async {
    try {
      final Map<String, dynamic> map = {
        'keperluan': keperluan,
        'nominal': nominal,
        'tanggal': tanggal,
      };
      if (keterangan != null && keterangan.isNotEmpty) {
        map['keterangan'] = keterangan;
      }
      if (userId != null) {
        map['user_id'] = userId;
      }

      if (buktiNotaBytes != null && buktiNotaFileName != null) {
        map['bukti_nota'] = MultipartFile.fromBytes(
          buktiNotaBytes,
          filename: buktiNotaFileName,
        );
      }

      final formData = FormData.fromMap(map);
      final response = await _dio.post(ApiConfig.kasKeluarEndpoint, data: formData);
      return KasKeluarModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Edit data pengeluaran kas keluar (web-compatible)
  Future<KasKeluarModel> updateKasKeluar(
    int id, {
    String? keperluan,
    int? nominal,
    String? tanggal,
    String? keterangan,
    int? userId,
    Uint8List? buktiNotaBytes,
    String? buktiNotaFileName,
    bool? hapusNota,
  }) async {
    try {
      final Map<String, dynamic> map = {};
      if (keperluan != null) map['keperluan'] = keperluan;
      if (nominal != null) map['nominal'] = nominal;
      if (tanggal != null) map['tanggal'] = tanggal;
      if (keterangan != null) map['keterangan'] = keterangan;
      if (userId != null) map['user_id'] = userId;
      if (hapusNota != null && hapusNota) map['hapus_nota'] = 'true';

      if (buktiNotaBytes != null && buktiNotaFileName != null) {
        map['bukti_nota'] = MultipartFile.fromBytes(
          buktiNotaBytes,
          filename: buktiNotaFileName,
        );
      }

      final formData = FormData.fromMap(map);
      final response = await _dio.put('${ApiConfig.kasKeluarEndpoint}/$id', data: formData);
      return KasKeluarModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<void> deleteKasKeluar(int id) async {
    try {
      await _dio.delete('${ApiConfig.kasKeluarEndpoint}/$id');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // =========================================================================
  // KATEGORI IURAN
  // =========================================================================
  Future<List<KategoriModel>> getKategori() async {
    try {
      final response = await _dio.get(ApiConfig.kategoriEndpoint);
      final list = response.data as List<dynamic>;
      return list.map((e) => KategoriModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<KategoriModel> createKategori({
    required String namaIuran,
    required String jenis,
    required int nominal,
    bool isActive = true,
  }) async {
    try {
      final response = await _dio.post(
        ApiConfig.kategoriEndpoint,
        data: {
          'nama_iuran': namaIuran,
          'jenis': jenis,
          'nominal': nominal,
          'is_active': isActive,
        },
      );
      return KategoriModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<KategoriModel> updateKategori(
    int id, {
    String? namaIuran,
    String? jenis,
    int? nominal,
    bool? isActive,
  }) async {
    try {
      final Map<String, dynamic> data = {};
      if (namaIuran != null) data['nama_iuran'] = namaIuran;
      if (jenis != null) data['jenis'] = jenis;
      if (nominal != null) data['nominal'] = nominal;
      if (isActive != null) data['is_active'] = isActive;

      final response = await _dio.put('${ApiConfig.kategoriEndpoint}/$id', data: data);
      return KategoriModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<void> deleteKategori(int id) async {
    try {
      await _dio.delete('${ApiConfig.kategoriEndpoint}/$id');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // =========================================================================
  // METODE PEMBAYARAN (REKENING & QRIS)
  // =========================================================================
  Future<List<MetodeModel>> getMetode() async {
    try {
      final response = await _dio.get(ApiConfig.metodeEndpoint);
      final list = response.data as List<dynamic>;
      return list.map((e) => MetodeModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Tambah rekening / QRIS baru (web-compatible)
  Future<MetodeModel> createMetode({
    required String namaBankEwallet,
    required String nomorRekening,
    required String atasNama,
    Uint8List? qrisImageBytes,
    String? qrisImageFileName,
  }) async {
    try {
      final Map<String, dynamic> map = {
        'nama_bank_ewallet': namaBankEwallet,
        'nomor_rekening': nomorRekening,
        'atas_nama': atasNama,
      };

      if (qrisImageBytes != null && qrisImageFileName != null) {
        map['qris_image'] = MultipartFile.fromBytes(
          qrisImageBytes,
          filename: qrisImageFileName,
        );
      }

      final formData = FormData.fromMap(map);
      final response = await _dio.post(ApiConfig.metodeEndpoint, data: formData);
      return MetodeModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Edit rekening / QRIS (web-compatible)
  Future<MetodeModel> updateMetode(
    int id, {
    String? namaBankEwallet,
    String? nomorRekening,
    String? atasNama,
    Uint8List? qrisImageBytes,
    String? qrisImageFileName,
    bool? hapusQris,
  }) async {
    try {
      final Map<String, dynamic> map = {};
      if (namaBankEwallet != null) map['nama_bank_ewallet'] = namaBankEwallet;
      if (nomorRekening != null) map['nomor_rekening'] = nomorRekening;
      if (atasNama != null) map['atas_nama'] = atasNama;
      if (hapusQris != null && hapusQris) map['hapus_qris'] = 'true';

      if (qrisImageBytes != null && qrisImageFileName != null) {
        map['qris_image'] = MultipartFile.fromBytes(
          qrisImageBytes,
          filename: qrisImageFileName,
        );
      }

      final formData = FormData.fromMap(map);
      final response = await _dio.put('${ApiConfig.metodeEndpoint}/$id', data: formData);
      return MetodeModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<void> deleteMetode(int id) async {
    try {
      await _dio.delete('${ApiConfig.metodeEndpoint}/$id');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // =========================================================================
  // DATA WARGA & USER
  // =========================================================================
  Future<List<UserModel>> getAllUsers({String? role}) async {
    try {
      final Map<String, dynamic> params = {};
      if (role != null) params['role'] = role;
      final response = await _dio.get(ApiConfig.usersEndpoint, queryParameters: params);
      final list = response.data as List<dynamic>;
      return list.map((e) => UserModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<UserModel> getUserProfile(int userId) async {
    try {
      final response = await _dio.get('${ApiConfig.usersEndpoint}/$userId');
      return UserModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<UserModel> createUser({
    required String namaKk,
    required String noRumah,
    String? noHp,
    required String email,
    required String password,
    String role = 'warga',
    String statusHuni = 'Tetap',
  }) async {
    try {
      final response = await _dio.post(
        ApiConfig.usersEndpoint,
        data: {
          'nama_kk': namaKk,
          'no_rumah': noRumah,
          'no_hp': noHp,
          'email': email,
          'password': password,
          'role': role,
          'status_huni': statusHuni,
        },
      );
      return UserModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<UserModel> updateUser(
    int id, {
    String? namaKk,
    String? noRumah,
    String? noHp,
    String? email,
    String? password,
    String? role,
    String? statusHuni,
  }) async {
    try {
      final Map<String, dynamic> data = {};
      if (namaKk != null) data['nama_kk'] = namaKk;
      if (noRumah != null) data['no_rumah'] = noRumah;
      if (noHp != null) data['no_hp'] = noHp;
      if (email != null) data['email'] = email;
      if (password != null && password.isNotEmpty) data['password'] = password;
      if (role != null) data['role'] = role;
      if (statusHuni != null) data['status_huni'] = statusHuni;

      final response = await _dio.put('${ApiConfig.usersEndpoint}/$id', data: data);
      return UserModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<void> deleteUser(int id) async {
    try {
      await _dio.delete('${ApiConfig.usersEndpoint}/$id');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // =========================================================================
  // ERROR HANDLER
  // =========================================================================
  String _handleDioError(DioException e) {
    if (e.response != null && e.response?.data != null) {
      final data = e.response?.data;
      if (data is Map && data.containsKey('detail')) {
        return data['detail'].toString();
      }
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'Koneksi ke backend gagal. Pastikan server aktif di ${ApiConfig.baseUrl}.';
    }
    return 'Terjadi kendala jaringan: ${e.message}';
  }
}
