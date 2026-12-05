import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/transaksi_model.dart';
import '../../providers/simulation_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../utils/format.dart';
import '../../widgets/app_icon_box.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/sim_off_placeholder.dart';

/// Rentang hari simulasi (indeks hari ke-0 = tanggal mulai) untuk 1 periode.
class _Range {
  final int start;
  final int end; // inklusif
  final String label;
  final String sub;
  const _Range(this.start, this.end, this.label, this.sub);
}

class InsightTab extends StatefulWidget {
  const InsightTab({super.key});
  @override
  State<InsightTab> createState() => _InsightTabState();
}

class _InsightTabState extends State<InsightTab> {
  String _filter = 'Bulan';

  /// Periode yang sedang dilihat. null = ikut periode berjalan (terbaru).
  int? _offset;

  String _formatRp(double angka) => Fmt.rp(angka);

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  // ============================================================
  // LOGIKA PERIODE (Minggu / Bulan / Tahun)
  // ============================================================

  /// Nomor periode yang memuat hari simulasi saat ini.
  int _currentOffset(String filter, DateTime start, int totalHari) {
    if (filter == 'Minggu') return totalHari ~/ 7;
    final cur = start.add(Duration(days: totalHari));
    if (filter == 'Bulan') {
      return (cur.year - start.year) * 12 + (cur.month - start.month);
    }
    return cur.year - start.year;
  }

  _Range _rangeFor(String filter, DateTime start, int offset) {
    final fmt = DateFormat('dd MMM', 'id_ID');
    String dateOf(int idx) => fmt.format(start.add(Duration(days: idx)));

    if (filter == 'Minggu') {
      final s = offset * 7;
      final e = s + 6;
      return _Range(s, e, 'Minggu ke-${offset + 1}', '${dateOf(s)} – ${dateOf(e)}');
    }

    if (filter == 'Bulan') {
      final first = DateTime(start.year, start.month + offset, 1);
      final next = DateTime(start.year, start.month + offset + 1, 1);
      final s = max(0, first.difference(start).inDays);
      final e = next.difference(start).inDays - 1;
      return _Range(s, e, DateFormat('MMMM yyyy', 'id_ID').format(first),
          '${dateOf(s)} – ${dateOf(e)}');
    }

    final first = DateTime(start.year + offset, 1, 1);
    final next = DateTime(start.year + offset + 1, 1, 1);
    final s = max(0, first.difference(start).inDays);
    final e = next.difference(start).inDays - 1;
    return _Range(s, e, 'Tahun ${first.year}', '${dateOf(s)} – ${dateOf(e)}');
  }

  void _pilihFilter(String f) => setState(() {
        _filter = f;
        _offset = null; // kembali ke periode berjalan
      });

  @override
  Widget build(BuildContext context) {
    final sim = context.watch<SimulationProvider>();
    final s = sim.state;

    if (sim.isOff) {
      return const SimOffPlaceholder(
        title: 'Insight',
        icon: Icons.pie_chart_rounded,
        color: AppIcons.purple,
        description: 'Analisis kebiasaan, risiko, dan tren saldo harianmu akan muncul setelah simulasi dimulai.',
      );
    }

    // ---- Periode yang dipilih ----
    final start = _dateOnly(s.startDate ?? DateTime.now());
    final currentOffset = _currentOffset(_filter, start, s.totalHari);
    final int offset = (_offset ?? currentOffset).clamp(0, currentOffset).toInt();
    final range = _rangeFor(_filter, start, offset);
    final isCurrent = offset == currentOffset;

    // ---- Transaksi dalam periode ----
    final trxPeriode = s.transaksiList
        .where((t) => t.hariKe >= range.start && t.hariKe <= range.end)
        .toList();
    final totalPemasukan = trxPeriode.where((t) => t.isPemasukan).fold(0.0, (a, t) => a + t.jumlah);
    final totalPengeluaranSemua = trxPeriode.where((t) => !t.isPemasukan).fold(0.0, (a, t) => a + t.jumlah);

    // ---- Alokasi kategori (tanpa Tabungan) ----
    final Map<String, double> kategoriMap = {};
    for (final t in trxPeriode.where((t) => !t.isPemasukan)) {
      if (t.kategori == 'Tabungan') continue;
      kategoriMap[t.kategori] = (kategoriMap[t.kategori] ?? 0) + t.jumlah;
    }
    final totalPengeluaran = kategoriMap.values.fold(0.0, (a, b) => a + b);

    final pieSections = <PieChartSectionData>[];
    kategoriMap.forEach((key, value) {
      if (value > 0) {
        pieSections.add(PieChartSectionData(color: AppIcons.kategori(key).color, value: value, title: '', radius: 20));
      }
    });

    // ---- Tren saldo harian dalam periode ----
    final spots = _trenSaldo(s.saldoAwal, s.transaksiList, range, s.totalHari);
    final minY = spots.map((e) => e.y).reduce(min);
    final maxY = spots.map((e) => e.y).reduce(max);
    final padY = max((maxY - minY) * 0.1, 1.0);
    final xInterval = max(1.0, (spots.length / 5).ceilToDouble());

    return Scaffold(
      backgroundColor: AppColors.card(context),
      appBar: AppBar(leadingWidth: 56, centerTitle: false, leading: const AppBarLogo(), title: const Text('Insight', style: TextStyle(fontWeight: FontWeight.bold)), backgroundColor: AppColors.card(context), elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== FILTER (Minggu, Bulan, Tahun) =====
            Container(
              decoration: BoxDecoration(color: AppColors.surface(context), borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: ['Minggu', 'Bulan', 'Tahun'].map((e) => Expanded(
                  child: GestureDetector(
                    onTap: () => _pilihFilter(e),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(color: _filter == e ? AppColors.primaryGreen : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                      child: Text(e, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: _filter == e ? Colors.white : AppColors.textSub(context))),
                    ),
                  ),
                )).toList(),
              ),
            ),
            const SizedBox(height: 12),

            // ===== NAVIGASI PERIODE (mundur / maju) =====
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Sebelumnya',
                  onPressed: offset > 0 ? () => setState(() => _offset = offset - 1) : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                  color: AppColors.primaryGreen,
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: isCurrent ? null : () => setState(() => _offset = null),
                    child: Column(
                      children: [
                        Text(range.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.text(context))),
                        const SizedBox(height: 2),
                        Text(isCurrent ? '${range.sub} • sekarang' : '${range.sub} • ketuk untuk kembali',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: AppColors.textSub(context))),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Berikutnya',
                  onPressed: offset < currentOffset ? () => setState(() => _offset = offset + 1) : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                  color: AppColors.primaryGreen,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ===== RINGKASAN =====
            Row(
              children: [
                Expanded(child: _summaryBox('Total Pemasukan', totalPemasukan, AppColors.primaryGreen, Icons.south_west_rounded)),
                const SizedBox(width: 12),
                Expanded(child: _summaryBox('Total Pengeluaran', totalPengeluaranSemua, AppColors.dangerRed, Icons.north_east_rounded)),
              ],
            ),
            const SizedBox(height: 24),

            // ===== PIE CHART ALOKASI =====
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppColors.card(context), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border(context))),
              child: pieSections.isEmpty
                  ? Center(child: Text('Belum ada pengeluaran di periode ini', style: TextStyle(color: AppColors.textSub(context))))
                  : Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: SizedBox(height: 150, child: PieChart(PieChartData(sectionsSpace: 2, centerSpaceRadius: 50, sections: pieSections))),
                        ),
                        Expanded(
                          flex: 3,
                          child: Column(
                            children: kategoriMap.entries.map((e) {
                              final st = AppIcons.kategori(e.key);
                              final pct = totalPengeluaran > 0 ? (e.value / totalPengeluaran * 100).toStringAsFixed(0) : '0';
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(children: [
                                  AppIconBox(icon: st.icon, color: st.color, size: 24, radius: 7, iconSize: 14),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(e.key, style: const TextStyle(fontSize: 12))),
                                  Text('$pct%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                ]),
                              );
                            }).toList(),
                          ),
                        )
                      ],
                    ),
            ),
            const SizedBox(height: 24),

            // ===== LINE CHART =====
            Text('Tren Saldo (${range.label})', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text(context))),
            const SizedBox(height: 16),
            Container(
              height: 220,
              padding: const EdgeInsets.fromLTRB(12, 16, 16, 8),
              decoration: BoxDecoration(color: AppColors.card(context), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border(context))),
              child: LineChart(
                LineChartData(
                  minY: minY - padY,
                  maxY: maxY + padY,
                  gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.border(context), strokeWidth: 1, dashArray: [4, 4])),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        interval: xInterval,
                        getTitlesWidget: (value, meta) {
                          final day = range.start + value.toInt();
                          final label = DateFormat('d MMM', 'id_ID').format(start.add(Duration(days: day)));
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(label, style: TextStyle(fontSize: 9, color: AppColors.textSub(context))),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (touched) => touched.map((t) {
                        final day = range.start + t.x.toInt();
                        final tgl = Fmt.hariTanggalRingkas(start.add(Duration(days: day)));
                        return LineTooltipItem('$tgl\n${_formatRp(t.y)}',
                            const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold));
                      }).toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: spots.length > 2,
                      color: AppColors.primaryGreen,
                      barWidth: 3,
                      dotData: FlDotData(show: spots.length <= 8),
                      belowBarData: BarAreaData(show: true, color: AppColors.primaryGreen.withValues(alpha: 0.1)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Saldo akhir tiap hari dalam [range], dibatasi sampai hari simulasi saat ini.
  List<FlSpot> _trenSaldo(double saldoAwal, List<TransaksiModel> trx, _Range range, int totalHari) {
    final delta = <int, double>{};
    for (final t in trx) {
      delta[t.hariKe] = (delta[t.hariKe] ?? 0) + (t.isPemasukan ? t.jumlah : -t.jumlah);
    }

    double running = saldoAwal;
    for (int d = 0; d < range.start; d++) {
      running += delta[d] ?? 0;
    }

    final last = min(range.end, totalHari);
    final spots = <FlSpot>[];
    for (int d = range.start; d <= last; d++) {
      running += delta[d] ?? 0;
      spots.add(FlSpot((d - range.start).toDouble(), running));
    }

    if (spots.isEmpty) spots.add(FlSpot(0, running));
    if (spots.length == 1) spots.add(FlSpot(1, spots.first.y));
    return spots;
  }

  Widget _summaryBox(String title, double amount, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Row(children: [
        AppIconBox(icon: icon, color: color, size: 34, radius: 10),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 11, color: color)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(_formatRp(amount), style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
            ),
          ]),
        ),
      ]),
    );
  }
}
