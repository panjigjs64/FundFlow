import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/simulation_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../widgets/app_icon_box.dart';
import '../../widgets/app_logo.dart';
import '../main_nav_page.dart';
import '../../utils/format.dart';
import '../../widgets/transaksi_dialog.dart';
import '../../widgets/dashboard_off_view.dart';
import '../../widgets/ews_dialog.dart';
import '../../widgets/event_dialog.dart';         // IMPORT EVENT
import '../../widgets/achievement_dialog.dart';   // IMPORT ACHIEVEMENT
import '../setup_simulation_page.dart';
import '../notifikasi_page.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  String _formatRp(double angka) => Fmt.rp(angka);

  void _showTambahTransaksi(BuildContext context, bool isPemasukan) {
    final sim = context.read<SimulationProvider>();
    showDialog(
      context: context,
      builder: (_) => TransaksiDialog(
        isPemasukanDefault: isPemasukan,
        onSubmit: (ket, jumlah, isPem, kategori) async {
          await sim.tambahTransaksi(keterangan: ket, jumlah: jumlah, isPemasukan: isPem, kategori: kategori);
          if (context.mounted) await showEwsIfAny(context);
        },
      ),
    );
  }

  // ============================================================
  // ==================== HANDLE MAJU HARI ======================
  // ============================================================
  Future<void> _handleMajuHari(BuildContext context) async {
    final sim = context.read<SimulationProvider>();
    
    // 1. Maju Hari
    final event = await sim.majuHari();
    if (!context.mounted) return;

    // 2. Tampilkan Event (Jika ada)
    if (event != null) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => EventDialog(
          event: event,
          saldoSaatIni: sim.state.saldo,
          danaDarurat: sim.state.totalDanaDarurat,
          onTerima: (sumber) async {
            Navigator.pop(ctx);
            await sim.terimaEvent(sumber);
          },
          onTolak: () async {
            Navigator.pop(ctx);
            final diambil = await sim.tolakEvent();
            if (diambil != null && context.mounted) {
              showEventDecisionNotice(
                  context, diambil.judul, diambil.tolakLabel, diambil.tolakNotif);
            }
          },
        ),
      );
    }

    // 3. Tampilkan Achievement (Jika ada yang baru terbuka)
    while (sim.newAchievements.isNotEmpty) {
      final achievement = sim.newAchievements.first;
      if (!context.mounted) break;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AchievementDialog(achievement: achievement),
      );
      sim.clearNewAchievements();
    }

    // 4. Peringatan dini saldo (alert 1 / 2 / terakhir)
    if (context.mounted) await showEwsIfAny(context);
  }

  @override
  Widget build(BuildContext context) {
    final sim = context.watch<SimulationProvider>();
    final s = sim.state;
    final ews = sim.ewsStatus; // live: level 0 = aman -> peringatan hilang
    final user = context.watch<AuthProvider>().currentUser;

    if (sim.isOff) {
      return Scaffold(
        backgroundColor: AppColors.bg(context),
        body: DashboardOffView(
          namaDepan: user?.nama.split(' ').first ?? 'User',
          onMulai: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const SetupSimulationPage())),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.card(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER
              Row(
                children: [
                  const AppLogo(size: 32, showName: true),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotifikasiPage())),
                    child: AppIconBox(icon: Icons.notifications_rounded, color: AppColors.orange, size: 40, radius: 12, iconSize: 22),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Halo, ${user?.nama.split(' ').first ?? 'User'}! 👋', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.text(context))),
              Text('Langkah kecil hari ini, untuk masa depanmu.', style: TextStyle(fontSize: 12, color: AppColors.textSub(context))),
              const SizedBox(height: 24),

              // KARTU SALDO
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: AppColors.primaryGreen.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Periode ${s.currentPeriod} • ${s.periodeLabel}', style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today_outlined, color: Colors.white70, size: 12),
                                  const SizedBox(width: 6),
                                  Flexible(child: Text(Fmt.hariTanggal(s.currentRealDate), overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600))),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (ews.level > 0) _ewsChip(context, ews.level),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('Total Saldo', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(_formatRp(s.saldo), style: TextStyle(color: _saldoColor(ews.level), fontSize: 28, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _miniStat(Icons.arrow_downward, 'Pemasukan', _formatRp(s.totalPemasukan)),
                        const SizedBox(width: 16),
                        _miniStat(Icons.arrow_upward, 'Pengeluaran', _formatRp(s.totalPengeluaran)),
                      ],
                    )
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // TOMBOL MAJU HARI (Memicu Event & Achievement)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _handleMajuHari(context), // PANGGIL FUNGSI INI
                      icon: const Icon(Icons.fast_forward_rounded, size: 20),
                      label: const Text('MAJU HARI (TEST)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                      style: ElevatedButton.styleFrom(
                        // biru pekat agar teks putih terbaca jelas (sebelumnya biru muda pucat)
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: const Color(0xFF2563EB).withValues(alpha: 0.4),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // AKSI CEPAT
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _actionBtn(context, Icons.add_circle_rounded, AppColors.primaryGreen, 'Tambah', () => _showTambahTransaksi(context, false)),
                  _actionBtn(context, Icons.receipt_long_rounded, AppIcons.blue, 'Transaksi', () => NavController.goTo(NavController.transaksi)),
                  _actionBtn(context, Icons.flag_rounded, AppColors.orange, 'Target', () => NavController.goTo(NavController.target)),
                  _actionBtn(context, Icons.pie_chart_rounded, AppIcons.purple, 'Insight', () => NavController.goTo(NavController.insight)),
                ],
              ),
              const SizedBox(height: 24),

              // TRANSAKSI TERAKHIR
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Transaksi Terakhir', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
                  TextButton(onPressed: () => NavController.goTo(NavController.transaksi), child: const Text('Lihat Semua', style: TextStyle(color: AppColors.primaryGreen, fontSize: 12)))
                ],
              ),
              const SizedBox(height: 8),
              ...s.transaksiList.reversed.take(3).map((t) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: AppColors.card(context),
                elevation: 0,
                shape: RoundedRectangleBorder(side: BorderSide(color: AppColors.border(context)), borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: AppIconBox(
                    icon: AppIcons.kategori(t.isPemasukan ? 'Pemasukan' : t.kategori).icon,
                    color: AppIcons.kategori(t.isPemasukan ? 'Pemasukan' : t.kategori).color,
                    size: 42,
                  ),
                  title: Text(t.keterangan, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.text(context))),
                  subtitle: Text('${t.kategori} • ${Fmt.hariTanggalRingkas(t.tanggal)}', style: TextStyle(fontSize: 12, color: AppColors.textSub(context))),
                  trailing: Text('${t.isPemasukan ? '+' : '-'}${_formatRp(t.jumlah)}', style: TextStyle(fontWeight: FontWeight.bold, color: t.isPemasukan ? AppColors.primaryGreen : AppColors.dangerRed)),
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  Color _saldoColor(int level) {
    switch (level) {
      case 1:
        return const Color(0xFFFDE047); // kuning
      case 2:
        return const Color(0xFFFDBA74); // oranye
      case 3:
        return const Color(0xFFFF8A80); // merah muda terang
      default:
        return Colors.white;
    }
  }

  Widget _ewsChip(BuildContext context, int level) {
    final label = level == 1 ? 'Waspada' : (level == 2 ? 'Hati-hati' : 'Kritis');
    final color = ewsColor(level);
    return InkWell(
      onTap: () => showEwsPreview(context),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(level == 3 ? Icons.error_rounded : Icons.warning_amber_rounded, color: color, size: 16),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w800)),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, color: color, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _miniStat(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 16),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        )
      ],
    );
  }

  Widget _actionBtn(BuildContext context, IconData icon, Color color, String label, VoidCallback onTap) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AppIconBox(icon: icon, color: color, size: 56, radius: 16, iconSize: 26),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSub(context))),
      ],
    );
  }
}