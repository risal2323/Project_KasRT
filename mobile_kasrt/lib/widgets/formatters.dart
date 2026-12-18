import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_theme.dart';

class Formatters {
  static final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  /// Format angka ke Rupiah (contoh: 50000 -> "Rp 50.000")
  static String rupiah(num amount) {
    return _currencyFormat.format(amount);
  }

  /// Format tanggal (contoh: "2026-11-18" -> "18 Nov 2026")
  static String tanggal(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy', 'id_ID').format(date);
    } catch (_) {
      try {
        final date = DateTime.parse(dateStr);
        return DateFormat('dd MMM yyyy').format(date);
      } catch (_) {
        return dateStr;
      }
    }
  }

  /// Widget Badge Status Pembayaran (pending, lunas, ditolak)
  static Widget statusBadge(String status) {
    Color bg;
    Color fg;
    String label;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'lunas':
        bg = AppTheme.success.withValues(alpha: 0.12);
        fg = AppTheme.success;
        label = 'Lunas';
        icon = Icons.check_circle_rounded;
        break;
      case 'ditolak':
        bg = AppTheme.error.withValues(alpha: 0.12);
        fg = AppTheme.error;
        label = 'Ditolak';
        icon = Icons.cancel_rounded;
        break;
      case 'pending':
      default:
        bg = AppTheme.warning.withValues(alpha: 0.15);
        fg = AppTheme.warning;
        label = 'Menunggu';
        icon = Icons.access_time_filled_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

