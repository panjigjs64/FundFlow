import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../data/event_data.dart';
import '../models/simulation_state.dart';
import '../models/user_model.dart';

/// Membuat rekap keuangan selama simulasi dalam bentuk PDF.
class PdfService {
  PdfService._();

  static const _brand = PdfColor.fromInt(0xFF20B493);
  static const _brandDark = PdfColor.fromInt(0xFF0B6B5A);
  static const _brandSoft = PdfColor.fromInt(0xFFE6F6F2);
  static const _danger = PdfColor.fromInt(0xFFE95252);
  static const _grey = PdfColor.fromInt(0xFF64748B);
  static const _line = PdfColor.fromInt(0xFFE2E8F0);

  static final NumberFormat _num = NumberFormat('#,##0', 'id_ID');

  static String _rp(num n) => 'Rp ${_num.format(n)}';
  static String _tgl(DateTime d) => DateFormat('dd MMM yyyy', 'id_ID').format(d);
  static String _tglHari(DateTime d) =>
      DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(d);

  /// Font bawaan PDF hanya mendukung karakter Latin dasar.
  /// Karakter lain (emoji, simbol) diganti agar tidak muncul kotak kosong.
  static String _clean(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r == 0x2022 || r == 0x2013 || r == 0x2014) {
        b.write('-');
      } else if (r < 256) {
        b.writeCharCode(r);
      }
    }
    return b.toString().trim();
  }

  // ============================================================
  // PUBLIC
  // ============================================================
  static Future<void> exportRekap(SimulationState s, UserModel? user) async {
    final bytes = await buildRekap(s, user);
    final name =
        'Rekap_FundFlow_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: name);
  }

  static Future<Uint8List> buildRekap(SimulationState s, UserModel? user) async {
    final logoData = await rootBundle.load('assets/images/logo_fundflow.png');
    final logo = pw.MemoryImage(logoData.buffer.asUint8List());

    final doc = pw.Document(
      title: 'Rekap Keuangan FundFlow',
      author: 'FundFlow',
    );

    final start = s.startDate ?? DateTime.now();
    final selisih = s.saldo - s.saldoAwal;

    // ---- pengeluaran per kategori (tanpa Tabungan) ----
    final kategori = <String, double>{};
    for (final t in s.transaksiList.where((t) => !t.isPemasukan)) {
      if (t.kategori == 'Tabungan') continue;
      kategori[t.kategori] = (kategori[t.kategori] ?? 0) + t.jumlah;
    }
    final totalKat = kategori.values.fold(0.0, (a, b) => a + b);
    final katList = kategori.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // ---- rekap per minggu ----
    final mingguMasuk = <int, double>{};
    final mingguKeluar = <int, double>{};
    for (final t in s.transaksiList) {
      final w = t.hariKe ~/ 7;
      if (t.isPemasukan) {
        mingguMasuk[w] = (mingguMasuk[w] ?? 0) + t.jumlah;
      } else {
        mingguKeluar[w] = (mingguKeluar[w] ?? 0) + t.jumlah;
      }
    }
    final jumlahMinggu = (s.totalHari ~/ 7) + 1;

    final transaksi = [...s.transaksiList]
      ..sort((a, b) => a.hariKe != b.hariKe
          ? a.hariKe.compareTo(b.hariKe)
          : a.tanggal.compareTo(b.tanggal));

    final unlocked = s.achievements.where((a) => a.unlocked).toList();

    final h1 = pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _brandDark);
    const small = pw.TextStyle(fontSize: 9, color: _grey);

    pw.Widget heading(String t) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
          child: pw.Text(t, style: h1),
        );

    pw.Widget tabel(List<String> headers, List<List<String>> rows,
        {Map<int, pw.Alignment>? align}) {
      return pw.TableHelper.fromTextArray(
        headers: headers,
        data: rows,
        headerStyle: pw.TextStyle(
            fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
        headerDecoration: const pw.BoxDecoration(color: _brand),
        cellStyle: const pw.TextStyle(fontSize: 9),
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        oddRowDecoration: const pw.BoxDecoration(color: _brandSoft),
        border: pw.TableBorder(horizontalInside: pw.BorderSide(color: _line, width: 0.5)),
        cellAlignments: align,
        headerAlignments: align,
      );
    }

    pw.Widget statBox(String label, String value, {PdfColor color = _brandDark}) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: _brandSoft,
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(label, style: small),
              pw.SizedBox(height: 3),
              pw.Text(value,
                  style: pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold, color: color)),
            ],
          ),
        ),
      );
    }

    pw.Widget bar(double fraction) {
      final filled = (fraction.clamp(0.0, 1.0) * 100).round();
      return pw.Row(children: [
        if (filled > 0)
          pw.Expanded(
              flex: filled,
              child: pw.Container(height: 6, color: _brand)),
        if (filled < 100)
          pw.Expanded(
              flex: 100 - filled,
              child: pw.Container(height: 6, color: _line)),
      ]);
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 32),
        header: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 8),
          decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _line, width: 1))),
          child: pw.Row(
            children: [
              pw.Image(logo, width: 28, height: 28),
              pw.SizedBox(width: 8),
              pw.Text('FundFlow',
                  style: pw.TextStyle(
                      fontSize: 15, fontWeight: pw.FontWeight.bold, color: _brandDark)),
              pw.Spacer(),
              pw.Text('Rekap Keuangan Simulasi', style: small),
            ],
          ),
        ),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('Halaman ${ctx.pageNumber} dari ${ctx.pagesCount}', style: small),
        ),
        build: (ctx) => [
          pw.SizedBox(height: 12),
          pw.Text('Rekap Hasil Keuangan',
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text('Dicetak ${_tglHari(DateTime.now())}', style: small),
          pw.SizedBox(height: 10),

          // identitas
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _line),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _kv('Nama', _clean(user?.nama ?? '-')),
                _kv('Email', _clean(user?.email ?? '-')),
                if ((user?.institusi ?? '').isNotEmpty)
                  _kv('Institusi', _clean(user!.institusi!)),
                _kv('Periode simulasi', s.periodeLabel),
                _kv('Mulai simulasi', _tglHari(start)),
                _kv('Lama simulasi', '${s.totalHari} hari (periode ke-${s.currentPeriod})'),
              ],
            ),
          ),

          // ringkasan
          heading('Ringkasan'),
          pw.Row(children: [
            statBox('Saldo awal', _rp(s.saldoAwal)),
            pw.SizedBox(width: 8),
            statBox('Saldo akhir', _rp(s.saldo)),
            pw.SizedBox(width: 8),
            statBox('Perubahan', '${selisih >= 0 ? '+' : '-'}${_rp(selisih.abs())}',
                color: selisih >= 0 ? _brandDark : _danger),
          ]),
          pw.SizedBox(height: 8),
          pw.Row(children: [
            statBox('Total pemasukan', _rp(s.totalPemasukan)),
            pw.SizedBox(width: 8),
            statBox('Total pengeluaran', _rp(s.totalPengeluaran), color: _danger),
            pw.SizedBox(width: 8),
            statBox('Dana darurat', _rp(s.totalDanaDarurat)),
          ]),

          // kategori
          heading('Pengeluaran per Kategori'),
          if (katList.isEmpty)
            pw.Text('Belum ada pengeluaran.', style: small)
          else
            tabel(
              ['Kategori', 'Jumlah', 'Porsi'],
              katList
                  .map((e) => [
                        _clean(e.key),
                        _rp(e.value),
                        '${(totalKat > 0 ? e.value / totalKat * 100 : 0).toStringAsFixed(0)}%',
                      ])
                  .toList(),
              align: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
              },
            ),

          // mingguan
          heading('Rekap per Minggu'),
          tabel(
            ['Minggu', 'Rentang tanggal', 'Pemasukan', 'Pengeluaran', 'Selisih'],
            List.generate(jumlahMinggu, (w) {
              final masuk = mingguMasuk[w] ?? 0;
              final keluar = mingguKeluar[w] ?? 0;
              final d = masuk - keluar;
              return [
                'Ke-${w + 1}',
                '${_tgl(start.add(Duration(days: w * 7)))} - ${_tgl(start.add(Duration(days: w * 7 + 6)))}',
                _rp(masuk),
                _rp(keluar),
                '${d >= 0 ? '+' : '-'}${_rp(d.abs())}',
              ];
            }),
            align: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
          ),

          // target
          heading('Target Keuangan'),
          if (s.targets.isEmpty)
            pw.Text('Belum ada target.', style: small)
          else
            ...s.targets.map((t) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 8),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(_clean(t.nama),
                              style: pw.TextStyle(
                                  fontSize: 10, fontWeight: pw.FontWeight.bold)),
                          pw.Text(
                              '${_rp(t.jumlahTerkumpul)} / ${_rp(t.jumlahTarget)}  (${(t.progress * 100).toStringAsFixed(0)}%)',
                              style: const pw.TextStyle(fontSize: 9)),
                        ],
                      ),
                      pw.SizedBox(height: 3),
                      bar(t.progress),
                      pw.SizedBox(height: 2),
                      pw.Text(t.labelPeriode, style: small),
                    ],
                  ),
                )),

          // beban wajib
          if (s.bebanWajib.isNotEmpty) ...[
            heading('Beban Wajib per Periode'),
            tabel(
              ['Nama', 'Jumlah'],
              [
                ...s.bebanWajib.map((b) => [_clean(b.nama), _rp(b.jumlah)]),
                ['Total', _rp(s.totalBebanWajib)],
              ],
              align: {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerRight},
            ),
          ],

          // pencapaian
          heading('Pencapaian'),
          pw.Text(
            unlocked.isEmpty
                ? 'Belum ada pencapaian yang terbuka.'
                : '${unlocked.length} dari ${s.achievements.length} pencapaian terbuka: ${unlocked.map((a) => _clean(a.judul)).join(', ')}.',
            style: const pw.TextStyle(fontSize: 10),
          ),

          // event
          if (s.eventLog.isNotEmpty) ...[
            heading('Kejadian Selama Simulasi'),
            ...s.eventLog.reversed.take(15).map((e) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 2),
                  child: pw.Text('- ${_clean(_namaEvent(e))}',
                      style: const pw.TextStyle(fontSize: 9)),
                )),
          ],

          // transaksi
          heading('Seluruh Transaksi (${transaksi.length})'),
          if (transaksi.isEmpty)
            pw.Text('Belum ada transaksi.', style: small)
          else
            tabel(
              ['Tanggal', 'Kategori', 'Keterangan', 'Jumlah'],
              transaksi
                  .map((t) => [
                        _tgl(t.tanggal),
                        _clean(t.kategori),
                        _clean(t.keterangan),
                        '${t.isPemasukan ? '+' : '-'}${_rp(t.jumlah)}',
                      ])
                  .toList(),
              align: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.centerRight,
              },
            ),
        ],
      ),
    );

    return doc.save();
  }

  /// Mengubah catatan log event (mis. 'ban_bocor_ditolak') menjadi teks terbaca.
  static String _namaEvent(String log) {
    final dilewati = log.endsWith('_ditolak') || log.endsWith('_ditolak_tanpa_denda');
    final id = log.replaceAll('_ditolak_tanpa_denda', '').replaceAll('_ditolak', '');
    final idx = EventData.all.indexWhere((e) => e.id == id);
    if (idx == -1) return log;
    final ev = EventData.all[idx];
    return dilewati ? '${ev.judul} (${ev.tolakLabel})' : '${ev.judul} (diterima)';
  }

  static pw.Widget _kv(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
        child: pw.Row(children: [
          pw.SizedBox(
              width: 100,
              child: pw.Text(k, style: const pw.TextStyle(fontSize: 9, color: _grey))),
          pw.Expanded(child: pw.Text(v, style: const pw.TextStyle(fontSize: 10))),
        ]),
      );
}
