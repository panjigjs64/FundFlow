import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../utils/format.dart';

class TransaksiDialog extends StatefulWidget {
  final bool isPemasukanDefault;
  final Function(String keterangan, double jumlah, bool isPemasukan, String kategori) onSubmit;

  const TransaksiDialog({
    super.key,
    required this.isPemasukanDefault,
    required this.onSubmit,
  });

  @override
  State<TransaksiDialog> createState() => _TransaksiDialogState();
}

class _TransaksiDialogState extends State<TransaksiDialog> {
  final _ketController = TextEditingController();
  final _jumlahController = TextEditingController();
  bool _isPemasukan = false;
  String _selectedKategori = 'Makanan';
  String? _error;

  @override
  void initState() {
    super.initState();
    _isPemasukan = widget.isPemasukanDefault;
  }

  void _submit() {
    final jumlah = Fmt.parseRp(_jumlahController.text) ?? 0;

    if (jumlah <= 0) {
      setState(() => _error = 'Isi jumlah dengan benar');
      return;
    }
    // Catatan opsional: kalau kosong, pakai nama kategori.
    final ket = _ketController.text.trim().isEmpty
        ? (_isPemasukan ? 'Pemasukan' : _selectedKategori)
        : _ketController.text.trim();
    widget.onSubmit(ket, jumlah, _isPemasukan, _isPemasukan ? 'Pemasukan' : _selectedKategori);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Toggle Pemasukan / Pengeluaran
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface(context),
                borderRadius: BorderRadius.circular(30),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _isPemasukan = false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: !_isPemasukan ? AppColors.primaryGreen : Colors.transparent,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text('Pengeluaran', textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold,
                            color: !_isPemasukan ? Colors.white : AppColors.textSub(context))),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _isPemasukan = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _isPemasukan ? AppColors.primaryGreen : Colors.transparent,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text('Pemasukan', textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold,
                            color: _isPemasukan ? Colors.white : AppColors.textSub(context))),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Kategori (Hanya muncul jika pengeluaran)
            if (!_isPemasukan) ...[
              const Text('Kategori', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 12,
                children: AppIcons.kategoriPengeluaran.map((name) {
                  final style = AppIcons.kategori(name);
                  final isSel = _selectedKategori == name;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedKategori = name),
                    child: SizedBox(
                      width: 62,
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: isSel ? style.color : style.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: isSel ? style.color : Colors.transparent, width: 1.5),
                            ),
                            child: Icon(style.icon, color: isSel ? Colors.white : style.color, size: 24),
                          ),
                          const SizedBox(height: 4),
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],

            // Input Nominal
            TextField(
              controller: _jumlahController,
              keyboardType: TextInputType.number,
              inputFormatters: [RupiahInputFormatter()],
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                prefixText: 'Rp ',
                prefixStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textSub(context)),
                hintText: '0',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),

            // Input Keterangan
            TextField(
              controller: _ketController,
              decoration: InputDecoration(
                labelText: 'Catatan (opsional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.dangerRed, fontSize: 12)),
            ],

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('SIMPAN', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }
}