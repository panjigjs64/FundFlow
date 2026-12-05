import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/simulation_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../theme/app_icons.dart';
import '../../widgets/app_icon_box.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/sim_off_placeholder.dart';

class TransaksiTab extends StatelessWidget {
  const TransaksiTab({super.key});

  String _formatRp(double angka) {
    return Fmt.rp(angka);
  }

  @override
  Widget build(BuildContext context) {
    final sim = context.watch<SimulationProvider>();
    if (sim.isOff) {
      return const SimOffPlaceholder(
        title: 'Transaksi',
        icon: Icons.receipt_long_rounded,
        color: AppIcons.blue,
        description: 'Riwayat pemasukan dan pengeluaranmu akan muncul di sini setelah simulasi dimulai.',
      );
    }
    final list = sim.state.transaksiList;

    return Scaffold(
      backgroundColor: AppColors.card(context),
      appBar: AppBar(
        leadingWidth: 56,
        leading: const AppBarLogo(),
        title: const Text('Transaksi', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.card(context),
        elevation: 0,
        centerTitle: true,
      ),
      body: list.isEmpty
          ? Center(child: Text('Belum ada transaksi', style: TextStyle(color: AppColors.textSub(context))))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              itemBuilder: (context, index) {
                final t = list[list.length - 1 - index]; // Terbaru di atas
                final dateStr = Fmt.hariTanggalJam(t.tanggal);
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border(context)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      AppIconBox(
                        icon: AppIcons.kategori(t.isPemasukan ? 'Pemasukan' : t.kategori).icon,
                        color: AppIcons.kategori(t.isPemasukan ? 'Pemasukan' : t.kategori).color,
                        size: 44,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.kategori.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSub(context))),
                            Text(t.keterangan, style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(dateStr, style: TextStyle(fontSize: 10, color: AppColors.textSub(context))),
                          ],
                        ),
                      ),
                      Text(
                        '${t.isPemasukan ? '+' : '-'} ${_formatRp(t.jumlah)}',
                        style: TextStyle(fontWeight: FontWeight.bold, color: t.isPemasukan ? AppColors.primaryGreen : AppColors.text(context)),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}