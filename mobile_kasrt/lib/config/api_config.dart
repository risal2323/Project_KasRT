import 'package:dio/dio.dart';

/// Konfigurasi URL dan Network Client untuk aplikasi mobile KasRT
class ApiConfig {
  /// Base URL backend FastAPI.
  /// 
  /// PETUNJUK PENGGANTIAN IP JIKA DIJALANKAN DI HP FISIK ATAU EMULATOR:
  /// 1. Windows / Web Desktop : 'http://127.0.0.1:8000'
  /// 2. Android Emulator Resmi: 'http://10.0.2.2:8000'
  /// 3. HP Fisik (Real Device) : Ganti dengan IP Address laptop/PC Anda di jaringan Wi-Fi yang sama,
  ///    misalnya: 'http://192.168.1.10:8000' (Cek IP via command 'ipconfig' di CMD).
  static const String baseUrl = 'http://127.0.0.1:8000';

  // Daftar Endpoint API
  static const String loginEndpoint = '/api/login';
  static const String usersEndpoint = '/api/users';
  static const String kategoriEndpoint = '/api/kategori';
  static const String metodeEndpoint = '/api/metode';
  static const String kasMasukEndpoint = '/api/kas-masuk';
  static const String kasKeluarEndpoint = '/api/kas-keluar';
  static const String dashboardEndpoint = '/api/dashboard';

  /// Format URL file uploads (bukti transfer, nota, atau QRIS)
  static String formatFileUrl(String? relativePath) {
    if (relativePath == null || relativePath.isEmpty) return '';
    if (relativePath.startsWith('http://') || relativePath.startsWith('https://')) {
      return relativePath;
    }
    return '$baseUrl$relativePath';
  }
}

/// Singleton ApiClient berbasis Dio untuk mempermudah HTTP request
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio dio;

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Logging interceptor untuk memudahkan debugging saat pengembangan
    dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestHeader: false,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
      ),
    );
  }
}

