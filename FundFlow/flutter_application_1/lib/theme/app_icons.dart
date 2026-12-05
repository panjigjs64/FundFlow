import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Pasangan ikon + warna. Dipakai di seluruh aplikasi agar gaya ikon seragam
/// (kotak membulat dengan warna lembut, seperti di dashboard saat simulasi off).
class AppIconStyle {
  final IconData icon;
  final Color color;
  const AppIconStyle(this.icon, this.color);
}

class AppIcons {
  AppIcons._();

  static const Color blue = Color(0xFF3B82F6);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color pink = Color(0xFFEC4899);
  static const Color slate = Color(0xFF64748B);

  /// Urutan kategori pengeluaran yang tampil di form transaksi.
  static const List<String> kategoriPengeluaran = [
    'Makanan',
    'Transportasi',
    'Belanja',
    'Pendidikan',
    'Kesehatan',
    'Tagihan',
    'Lainnya',
  ];

  static const Map<String, AppIconStyle> _kategori = {
    'Makanan': AppIconStyle(Icons.restaurant_rounded, AppColors.orange),
    'Transportasi': AppIconStyle(Icons.directions_bus_rounded, blue),
    'Belanja': AppIconStyle(Icons.shopping_bag_rounded, pink),
    'Pendidikan': AppIconStyle(Icons.school_rounded, purple),
    'Kesehatan': AppIconStyle(Icons.favorite_rounded, AppColors.dangerRed),
    'Tagihan': AppIconStyle(Icons.receipt_long_rounded, AppColors.deepTeal),
    'Lainnya': AppIconStyle(Icons.more_horiz_rounded, slate),
    'Pemasukan': AppIconStyle(Icons.south_west_rounded, AppColors.primaryGreen),
    'Beban Wajib': AppIconStyle(Icons.home_work_rounded, AppColors.deepTeal),
    'Tabungan': AppIconStyle(Icons.savings_rounded, AppColors.primaryGreen),
    'Event': AppIconStyle(Icons.celebration_rounded, AppColors.orange),
  };

  static AppIconStyle kategori(String name) =>
      _kategori[name] ?? _kategori['Lainnya']!;

  /// Ikon untuk beban wajib berdasarkan kata kunci nama (kos, makan, dst).
  static AppIconStyle beban(String nama) {
    final n = nama.toLowerCase();
    bool has(List<String> k) => k.any(n.contains);
    if (has(['kos', 'kost', 'sewa', 'kontrakan', 'asrama'])) {
      return const AppIconStyle(Icons.home_work_rounded, AppColors.deepTeal);
    }
    if (has(['makan', 'jajan', 'kuliner', 'sarapan'])) {
      return kategori('Makanan');
    }
    if (has(['transport', 'bensin', 'ojek', 'bus', 'krl', 'parkir'])) {
      return kategori('Transportasi');
    }
    if (has(['pulsa', 'internet', 'wifi', 'kuota', 'data'])) {
      return const AppIconStyle(Icons.wifi_rounded, blue);
    }
    if (has(['listrik', 'air', 'token'])) {
      return const AppIconStyle(Icons.bolt_rounded, AppColors.orange);
    }
    if (has(['ukt', 'spp', 'kuliah', 'buku', 'fotokopi'])) {
      return kategori('Pendidikan');
    }
    return kategori('Tagihan');
  }
}
