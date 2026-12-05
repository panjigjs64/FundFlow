import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_icon_box.dart';
import 'app_logo.dart';

/// Tampilan dashboard saat simulasi belum dimulai (OFF).
/// Berisi hero + maskot FANY, langkah memulai, fitur terkunci, dan tips.
class DashboardOffView extends StatelessWidget {
  final String namaDepan;
  final VoidCallback onMulai;

  const DashboardOffView({
    super.key,
    required this.namaDepan,
    required this.onMulai,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppLogo(size: 32, showName: true),
            const SizedBox(height: 16),
            Text('Halo, $namaDepan! 👋',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text(context))),
            const SizedBox(height: 16),
            _hero(context),
            const SizedBox(height: 28),
            _sectionTitle(context, 'Cara memulai'),
            const SizedBox(height: 12),
            _stepCard(context, Icons.account_balance_wallet_outlined,
                AppIcons.blue, 'Atur saldo awal',
                'Pilih periode simulasi lalu isi uang yang kamu pegang.'),
            _stepCard(context, Icons.checklist_rounded, AppColors.primaryGreen,
                'Catat beban wajib',
                'Masukkan kos, makan, transport, dan pengeluaran tetap lainnya.'),
            _stepCard(context, Icons.track_changes, AppColors.orange,
                'Tentukan target',
                'Siapkan dana darurat, UKT, atau liburan dengan tenggat jelas.'),
            const SizedBox(height: 20),
            _sectionTitle(context, 'Terbuka setelah simulasi dimulai'),
            const SizedBox(height: 12),
            _lockedCard(context, Icons.bar_chart_rounded, AppIcons.blue,
                'Ringkasan dashboard',
                'Saldo, pemasukan, beban, dan grafik pengeluaranmu dalam satu layar.'),
            _lockedCard(context, Icons.track_changes, AppColors.primaryGreen,
                'Goals dan pencapaian',
                'Pantau progres tiap target dan kumpulkan pencapaian.'),
            _lockedCard(context, Icons.lightbulb_outline, AppColors.orange,
                'Insight keuangan',
                'Analisis kebiasaan, risiko, dan tren saldo harianmu.'),
            const SizedBox(height: 20),
            _tips(context),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) => Text(text,
      style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.text(context)));

  // ============ HERO + MASKOT ============
  Widget _hero(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 8, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.isDark(context)
              ? [AppColors.darkHeaderGreen, AppColors.darkHeaderBlue]
              : [AppColors.headerGreenLight, AppColors.headerBlueLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: AppColors.primaryGreen.withValues(alpha: 0.18),
              blurRadius: 14,
              offset: const Offset(0, 6))
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pegang Kendali Keuangan Mahasiswamu Bersama FundFlow',
                    style: TextStyle(
                        fontSize: 17,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text(context))),
                const SizedBox(height: 8),
                Text(
                    'Mau lihat bagaimana uangmu bekerja? Atur strategi, catat pengeluaran, dan capai target keuanganmu di sini.',
                    style: TextStyle(
                        fontSize: 12, height: 1.4, color: AppColors.textSub(context))),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: onMulai,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Mulai Simulasi',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 4,
            child: Image.asset(
              'assets/images/fany_mascot.png',
              fit: BoxFit.contain,
              height: 190,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ],
      ),
    );
  }

  // ============ CARA MEMULAI ============
  Widget _iconBox(IconData icon, Color color) =>
      AppIconBox(icon: icon, color: color);

  Widget _stepCard(BuildContext context, IconData icon, Color color,
      String title, String desc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Row(
        children: [
          _iconBox(icon, color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.text(context))),
                const SizedBox(height: 2),
                Text(desc,
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSub(context))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============ TERKUNCI ============
  Widget _lockedCard(BuildContext context, IconData icon, Color color,
      String title, String desc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card(context).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Opacity(opacity: 0.75, child: _iconBox(icon, color)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text(context))),
                const SizedBox(height: 2),
                Text(desc,
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSub(context))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border(context)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline,
                    size: 11, color: AppColors.textSub(context)),
                const SizedBox(width: 3),
                Text('Terkunci',
                    style: TextStyle(
                        fontSize: 10, color: AppColors.textSub(context))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============ TIPS ============
  Widget _tips(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tips awal untuk mahasiswa',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text(context))),
          const SizedBox(height: 12),
          _tipRow(context, Icons.savings_outlined, 'Sisihkan di awal',
              'Pisahkan dana target sebelum membelanjakan sisanya.'),
          const SizedBox(height: 10),
          _tipRow(context, Icons.shield_outlined, 'Siapkan dana darurat',
              'Cadangan kecil mencegah satu kejutan merusak seluruh bulan.'),
        ],
      ),
    );
  }

  Widget _tipRow(
      BuildContext context, IconData icon, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.orange.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.orange),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text(context))),
              Text(desc,
                  style: TextStyle(
                      fontSize: 12, color: AppColors.textSub(context))),
            ],
          ),
        ),
      ],
    );
  }
}
