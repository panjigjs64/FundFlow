import 'dart:math';



class RandomEvent {
  final String id;
  final String judul;
  final String deskripsi;
  final double biaya;
  final double? hadiah;
  final double weight;
  final EventTipe tipe;

  /// Teks tombol alternatif (pengganti "tolak"). Tidak memotong saldo.
  final String tolakLabel;

  /// Notifikasi yang muncul bila user memilih alternatif tersebut.
  final String tolakNotif;

  const RandomEvent({
    required this.id, required this.judul, required this.deskripsi,
    this.biaya = 0, this.hadiah, required this.weight, required this.tipe,
    this.tolakLabel = 'Lewati',
    this.tolakNotif = '',
  });
}

enum EventTipe { pengeluaran, pemasukan, opsional }

class EventData {
  static const List<RandomEvent> all = [
    // ===== PENGELUARAN (BAD) =====
    RandomEvent(id: 'ban_bocor', tolakLabel: 'Tuntun Motor Dulu', tolakNotif: 'Kamu menuntun motor ke bengkel dan menunda tambal ban. Perjalanan jadi lebih lama dan melelahkan, tapi saldomu aman.', judul: 'Ban Motor Bocor', deskripsi: 'Di tengah jalan ban motor bocor. Harus tambal.', biaya: 30000, weight: 15, tipe: EventTipe.pengeluaran),
    RandomEvent(id: 'tugas_print', tolakLabel: 'Print Nanti Saja', tolakNotif: 'Kamu menunda print tugas. Deadline makin dekat, jadi usahakan selesai sebelum dikumpulkan. Saldomu tidak berkurang.', judul: 'Print Tugas', deskripsi: 'Dosen minta print tugas tebal. Kecebur biaya print.', biaya: 25000, weight: 15, tipe: EventTipe.pengeluaran),
    RandomEvent(id: 'sakit', tolakLabel: 'Istirahat di Kos', tolakNotif: 'Kamu memilih istirahat dan minum air hangat tanpa ke klinik. Semoga cepat pulih; kalau tidak membaik, sebaiknya tetap periksa. Saldomu aman.', judul: 'Sakit Demam', deskripsi: 'Kamu demam dan harus beli obat + periksa ke klinik.', biaya: 150000, weight: 12, tipe: EventTipe.pengeluaran),
    RandomEvent(id: 'kondangan', tolakLabel: 'Titip Salam Saja', tolakNotif: 'Kamu tidak hadir dan hanya menitipkan salam lewat pesan. Temanmu maklum, tapi kamu melewatkan momen kumpul bersama. Saldomu aman.', judul: 'Kondangan Teman', deskripsi: 'Teman sekelas nikah, wajib bawa kado + transport.', biaya: 200000, weight: 10, tipe: EventTipe.pengeluaran),
    RandomEvent(id: 'kuota_habis', tolakLabel: 'Pakai Wi-Fi Kampus', tolakNotif: 'Kamu pindah ke Wi-Fi kampus untuk ujian online. Koneksinya kadang tidak stabil, jadi tetap waspada. Saldomu aman.', judul: 'Kuota Habis', deskripsi: 'Kuota internet habis di tengah ujian online.', biaya: 50000, weight: 15, tipe: EventTipe.pengeluaran),
    RandomEvent(id: 'service_hp', tolakLabel: 'Pinjam HP Teman', tolakNotif: 'Kamu meminjam HP teman untuk sementara dan menunda service. Kurang nyaman, tapi pengeluaran besar bisa kamu atur dulu. Saldomu aman.', judul: 'HP Rusak', deskripsi: 'Layar HP tiba-tiba mati total. Harus service.', biaya: 350000, weight: 8, tipe: EventTipe.pengeluaran),

    // ===== PEMASUKAN (GOOD) =====
    RandomEvent(id: 'uang_bonus', judul: 'Uang Saku Bonus', deskripsi: 'Orang tua kirim uang saku tambahan.', hadiah: 250000, weight: 10, tipe: EventTipe.pemasukan),
    RandomEvent(id: 'freelance', judul: 'Proyek Freelance', deskripsi: 'Kamu dapat proyek freelance kecil dari kampus.', hadiah: 300000, weight: 8, tipe: EventTipe.pemasukan),
    RandomEvent(id: 'beasiswa', judul: 'Beasiswa Mini', deskripsi: 'Kamu menang lomba esai tingkat jurusan. Cuan!', hadiah: 500000, weight: 5, tipe: EventTipe.pemasukan),

    // ===== OPSIONAL =====
    RandomEvent(id: 'diskon_gadget', tolakLabel: 'Lewatkan Promo', tolakNotif: 'Kamu menahan diri dan melewatkan flash sale. Keputusan bijak untuk menjaga saldo dan fokus pada targetmu.', judul: 'Diskon Gadget', deskripsi: 'Ada flash sale gadget idaman. Mau beli?', biaya: 750000, weight: 10, tipe: EventTipe.opsional),
  ];

  /// Peluang event muncul tiap kali maju 1 hari (setelah masa jeda lewat).
  /// 10% ≈ rata-rata 1 event tiap ~10 hari.
  static const double peluangEventPerHari = 0.10;

  /// Jeda minimal (dalam hari) setelah event terakhir sebelum event baru boleh muncul.
  static const int jedaMinimalHari = 4;

  /// Maksimal event per 1 siklus periode (mencegah event menumpuk).
  static const int maksEventPerPeriode = 3;

  static final Random _random = Random();

  /// [hariSejakEventTerakhir] = jumlah hari sejak event terakhir (null = belum pernah).
  /// [eventPeriodeIni] = jumlah event yang sudah muncul di periode berjalan.
  static RandomEvent? rollEvent({
    int? hariSejakEventTerakhir,
    int eventPeriodeIni = 0,
  }) {
    if (eventPeriodeIni >= maksEventPerPeriode) return null;
    if (hariSejakEventTerakhir != null &&
        hariSejakEventTerakhir < jedaMinimalHari) {
      return null;
    }
    if (_random.nextDouble() > peluangEventPerHari) return null;

    final totalWeight = all.fold<double>(0, (s, e) => s + e.weight);
    var pick = _random.nextDouble() * totalWeight;
    for (final e in all) {
      pick -= e.weight;
      if (pick <= 0) return e;
    }
    return all.first;
  }
}
