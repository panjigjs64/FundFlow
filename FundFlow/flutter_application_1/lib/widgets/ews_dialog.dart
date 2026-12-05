import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/simulation_provider.dart';
import '../theme/app_colors.dart';
import 'app_icon_box.dart';

/// Menampilkan peringatan dini saldo (alert 1 / 2 / terakhir) bila ada yang baru.
/// Aman dipanggil kapan saja setelah aksi yang mengubah saldo.
Future<void> showEwsIfAny(BuildContext context) async {
  final sim = context.read<SimulationProvider>();
  final msg = sim.ewsMessage;
  if (msg == null) return;
  final title = sim.ewsTitle ?? 'Peringatan Dini';
  final level = sim.ewsLevel;
  sim.clearEwsMessage();
  if (!context.mounted) return;
  await _showEwsDialog(context, level, title, msg);
}

/// Warna tiap level peringatan (dipakai dialog, chip, dan warna saldo).
Color ewsColor(int level) => level == 1
    ? const Color(0xFFF59E0B)
    : (level == 2 ? AppColors.orange : AppColors.dangerRed);

/// Pratinjau penjelasan peringatan aktif (dari chip di kartu saldo).
Future<void> showEwsPreview(BuildContext context) async {
  final ews = context.read<SimulationProvider>().ewsStatus;
  if (ews.level == 0) return;
  await _showEwsDialog(context, ews.level, ews.title, ews.message);
}

Future<void> _showEwsDialog(
    BuildContext context, int level, String title, String msg) async {
  final Color color = ewsColor(level);

  await showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconBox(
            icon: level == 3 ? Icons.error_rounded : Icons.warning_amber_rounded,
            color: color,
            size: 56,
            radius: 16,
            iconSize: 30,
          ),
          const SizedBox(height: 12),
          // indikator tingkat (1 - 2 - 3)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) {
              final aktif = i < level;
              return Container(
                width: 28,
                height: 5,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: aktif ? color : AppColors.border(ctx),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text(ctx))),
          const SizedBox(height: 8),
          Text(msg,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12.5, height: 1.45, color: AppColors.textSub(ctx))),
        ],
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Mengerti', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    ),
  );
}

/// Notifikasi singkat untuk keputusan event (pengganti "tolak").
void showEventDecisionNotice(BuildContext context, String judul, String label, String pesan) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 7),
      backgroundColor: AppColors.card(context),
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.border(context)),
      ),
      content: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppIconBox(
            icon: Icons.notifications_active_rounded,
            color: Color(0xFFF59E0B),
            size: 36,
            radius: 10,
            iconSize: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$judul: $label',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text(context))),
                const SizedBox(height: 2),
                Text(pesan,
                    style: TextStyle(
                        fontSize: 11.5, height: 1.35, color: AppColors.textSub(context))),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
