import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Utilitas format yang dipakai di seluruh aplikasi FundFlow.
class Fmt {
  Fmt._();

  static final NumberFormat _rp =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  static final NumberFormat _angka = NumberFormat('#,##0', 'id_ID');

  /// 5000000 -> "Rp 5.000.000"
  static String rp(num angka) => _rp.format(angka);

  /// 5000000 -> "5.000.000" (tanpa simbol Rp)
  static String angka(num angka) => _angka.format(angka);

  /// "5.000.000" -> 5000000. Mengabaikan semua karakter selain digit.
  /// Mengembalikan null kalau tidak ada digit sama sekali.
  static double? parseRp(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return double.tryParse(digits);
  }

  /// Tanggal dengan nama hari. Contoh: "Rabu, 02 Des 2026"
  static String hariTanggal(DateTime d) =>
      DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(d);

  /// Versi ringkas. Contoh: "Rab, 02 Des"
  static String hariTanggalRingkas(DateTime d) =>
      DateFormat('EEE, dd MMM', 'id_ID').format(d);

  /// Dengan jam. Contoh: "Rabu, 02 Des 2026 • 08:30"
  static String hariTanggalJam(DateTime d) =>
      DateFormat('EEEE, dd MMM yyyy • HH:mm', 'id_ID').format(d);
}

/// Memformat input angka dengan titik pemisah ribuan saat user mengetik.
/// Contoh: mengetik 5000000 tampil sebagai 5.000.000
class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }

    // Hilangkan nol di depan ("007" -> "7"), tapi sisakan satu "0".
    final clean = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');

    final buf = StringBuffer();
    for (int i = 0; i < clean.length; i++) {
      final sisa = clean.length - i;
      buf.write(clean[i]);
      if (sisa > 1 && sisa % 3 == 1) buf.write('.');
    }
    final text = buf.toString();

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
