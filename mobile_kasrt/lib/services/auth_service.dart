import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/user_model.dart';

class AuthService {
  final Dio _dio = ApiClient().dio;

  static const String keyId = 'user_id';
  static const String keyNamaKk = 'nama_kk';
  static const String keyNoRumah = 'no_rumah';
  static const String keyRole = 'role';
  static const String keyEmail = 'email';
  static const String keyNoHp = 'no_hp';

  /// Login ke endpoint POST /api/login dan simpan data sesi ke SharedPreferences
  Future<UserModel> login(String email, String password) async {
    try {
      final response = await _dio.post(
        ApiConfig.loginEndpoint,
        data: {
          'email': email.trim(),
          'password': password,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final user = UserModel.fromJson(response.data as Map<String, dynamic>);
        await saveUserSession(user);
        return user;
      } else {
        throw 'Gagal login, periksa kembali email dan password.';
      }
    } on DioException catch (e) {
      if (e.response != null && e.response?.data != null) {
        final errorData = e.response?.data;
        if (errorData is Map && errorData.containsKey('detail')) {
          throw errorData['detail'].toString();
        }
      }
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout) {
        throw 'Tidak dapat terhubung ke server backend. Pastikan server sudah aktif di ${ApiConfig.baseUrl}.';
      }
      throw 'Terjadi kesalahan jaringan: ${e.message}';
    } catch (e) {
      throw e.toString();
    }
  }

  /// Simpan sesi user ke SharedPreferences
  Future<void> saveUserSession(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(keyId, user.id);
    await prefs.setString(keyNamaKk, user.namaKk);
    await prefs.setString(keyNoRumah, user.noRumah);
    await prefs.setString(keyRole, user.role);
    await prefs.setString(keyEmail, user.email);
    if (user.noHp != null) {
      await prefs.setString(keyNoHp, user.noHp!);
    }
  }

  /// Ambil data user yang sedang login dari SharedPreferences
  Future<UserModel?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(keyId);
    final namaKk = prefs.getString(keyNamaKk);
    final noRumah = prefs.getString(keyNoRumah);
    final role = prefs.getString(keyRole);
    final email = prefs.getString(keyEmail);
    final noHp = prefs.getString(keyNoHp);

    if (id != null && namaKk != null && role != null) {
      return UserModel(
        id: id,
        namaKk: namaKk,
        noRumah: noRumah ?? '',
        role: role,
        email: email ?? '',
        noHp: noHp,
      );
    }
    return null;
  }

  /// Hapus sesi saat logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}

