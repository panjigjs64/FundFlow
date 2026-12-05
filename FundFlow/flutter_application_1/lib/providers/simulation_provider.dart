import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/simulation_state.dart';
import '../models/beban_wajib_model.dart';
import '../models/target_model.dart';
import '../models/transaksi_model.dart';
import '../models/achievement_model.dart';
import '../data/event_data.dart';
import '../repositories/local_storage.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';

/// Hasil evaluasi peringatan dini saldo. level 0 = aman, 1..3 = alert 1..3.
class EwsResult {
  final int level;
  final String title;
  final String message;
  const EwsResult(this.level, this.title, this.message);
}

class SimulationProvider extends ChangeNotifier {
  final LocalStorage _storage = LocalStorage();

  SimulationState _state = SimulationState();
  String? _userId;

  List<BebanWajibModel> _draftBebanWajib = [];
  List<TargetModel> _draftTargets = [];

  final List<AchievementModel> _newAchievements = [];
  RandomEvent? _pendingEvent;
  String? _ewsMessage;
  String? _ewsTitle;
  int _ewsLevel = 0;

  // Peringatan dini saldo bertingkat
  double _saldoAwalPeriode = 0; // saldo saat periode berjalan dimulai (setelah beban wajib)
  double _carryOver = 0;        // sisa saldo periode lalu yang dibawa ke periode ini
  double get carryOver => _carryOver;
  int _ewsLevelShown = 0;       // level tertinggi yang sudah ditampilkan di periode ini

  // Pengatur frekuensi event acak
  int? _lastEventHari;      // totalHari saat event terakhir muncul
  int _eventPeriodeIni = 0; // jumlah event di periode berjalan

  // ===== GETTER =====
  SimulationState get state => _state;
  List<BebanWajibModel> get draftBebanWajib => _draftBebanWajib;
  List<TargetModel> get draftTargets => _draftTargets;
  List<AchievementModel> get newAchievements => _newAchievements;
  RandomEvent? get pendingEvent => _pendingEvent;
  String? get userId => _userId;
  String? get ewsMessage => _ewsMessage;
  String? get ewsTitle => _ewsTitle;
  int get ewsLevel => _ewsLevel;

  bool get isRunning => _state.status == SimulationStatus.running;
  bool get isIdle => _state.status == SimulationStatus.idle;
  bool get isSetup => _state.status == SimulationStatus.setup;
  bool get isFinished => _state.status == SimulationStatus.finished;
  /// Simulasi belum berjalan (belum dimulai, sedang setup, atau sudah selesai).
  bool get isOff => !isRunning;

  bool get isSetupLengkap =>
      _state.bebanWajib.isNotEmpty && _state.targets.isNotEmpty;

  double get totalBebanWajib =>
      _state.bebanWajib.fold(0.0, (s, b) => s + b.jumlah);

  // ============================================================
  // ==================== NOTIFIKASI GETTER =====================
  // ============================================================
  List<Map<String, dynamic>> get notifikasiList {
    final list = <Map<String, dynamic>>[];

    // 1. EWS (3 level)
    final ews = _evaluasiEws();
    if (ews.level > 0) {
      list.add({
        'title': ews.title,
        'desc': ews.message,
        'icon': ews.level == 3 ? Icons.error_rounded : Icons.warning_amber_rounded,
        'color': ews.level == 1
            ? const Color(0xFFF59E0B)
            : (ews.level == 2 ? AppColors.orange : AppColors.dangerRed),
        'time': 'Baru saja',
      });
    }

    // 2. Target
    for (final t in _state.targets) {
      if (t.progress >= 1.0) {
        list.add({
          'title': 'Target Tercapai!',
          'desc': 'Selamat! Target ${t.nama} sudah terkumpul 100%.',
          'icon': Icons.emoji_events,
          'color': AppColors.primaryGreen,
          'time': 'Hari ini',
        });
      } else if (t.progress >= 0.8) {
        list.add({
          'title': 'Target Hampir Tercapai',
          'desc': '${t.nama} sudah mencapai ${(t.progress * 100).toStringAsFixed(0)}%.',
          'icon': Icons.flag,
          'color': AppColors.primaryBlue,
          'time': '1 hari lalu',
        });
      }
    }

    // 3. Keputusan event (alternatif tanpa biaya)
    final ditolak = _state.eventLog
        .where((e) => e.endsWith('_ditolak'))
        .toList()
        .reversed
        .take(5);
    for (final log in ditolak) {
      final id = log.substring(0, log.length - '_ditolak'.length);
      final idx = EventData.all.indexWhere((e) => e.id == id);
      if (idx == -1) continue;
      final ev = EventData.all[idx];
      list.add({
        'title': '${ev.judul}: ${ev.tolakLabel}',
        'desc': ev.tolakNotif,
        'icon': Icons.notifications_active_rounded,
        'color': const Color(0xFFF59E0B),
        'time': 'Keputusanmu',
      });
    }

    return list;
  }

  // ============================================================
  // ==================== TREN KEUANGAN =========================
  // ============================================================
  List<FlSpot> getTrenKeuangan(String filter) {
    if (_state.transaksiList.isEmpty) return [const FlSpot(0, 0)];

    final trx = List<TransaksiModel>.from(_state.transaksiList)
      ..sort((a, b) => a.tanggal.compareTo(b.tanggal));

    List<FlSpot> spots = [];
    double runningSaldo = _state.saldoAwal;
    
    int dayLimit = filter == 'Minggu' ? 7 : (filter == 'Bulan' ? 30 : 365);
    if (_state.totalHari < dayLimit) dayLimit = _state.totalHari;

    int currentDay = 0;
    spots.add(FlSpot(0, runningSaldo)); 

    for (var t in trx) {
      if (t.hariKe > dayLimit) break;
      
      while (currentDay < t.hariKe && currentDay < dayLimit) {
        currentDay++;
        spots.add(FlSpot(currentDay.toDouble(), runningSaldo));
      }

      runningSaldo += t.isPemasukan ? t.jumlah : -t.jumlah;
      
      if (spots.isNotEmpty && spots.last.x == t.hariKe.toDouble()) {
        spots[spots.length - 1] = FlSpot(t.hariKe.toDouble(), runningSaldo);
      } else if (currentDay == t.hariKe) {
         spots.add(FlSpot(currentDay.toDouble(), runningSaldo));
      }
    }

    while (currentDay < dayLimit) {
      currentDay++;
      spots.add(FlSpot(currentDay.toDouble(), runningSaldo));
    }

    if (spots.length == 1) spots.add(FlSpot(1, runningSaldo));
    return spots;
  }

  // ============================================================
  // ==================== LOAD / PERSIST ========================
  // ============================================================
  Future<void> loadForUser(String userId) async {
    _userId = userId;
    final raw = await _storage.getSimulation(userId);

    if (raw == null) {
      _state = SimulationState();
    } else {
      _state = SimulationState(
        status: SimulationStatus.values.firstWhere((s) => s.name == (raw['status'] ?? 'idle'), orElse: () => SimulationStatus.idle),
        currentDay: raw['currentDay'] ?? 0,
        currentPeriod: raw['currentPeriod'] ?? 1,
        totalHari: raw['totalHari'] ?? 0,
        saldo: (raw['saldo'] ?? 0).toDouble(),
        saldoAwal: (raw['saldoAwal'] ?? 0).toDouble(),
        periode: raw['periode'] != null ? PeriodeType.values.firstWhere((p) => p.name == raw['periode'], orElse: () => PeriodeType.bulanan) : null,
        periodeHari: raw['periodeHari'],
        startDate: raw['startDate'] != null ? DateTime.parse(raw['startDate']) : null,
        bebanWajib: (raw['bebanWajib'] as List? ?? []).map((e) => BebanWajibModel.fromJson(e)).toList(),
        targets: (raw['targets'] as List? ?? []).map((e) => TargetModel.fromJson(e)).toList(),
        transaksiList: (raw['transaksiList'] as List? ?? []).map((e) => TransaksiModel.fromJson(e)).toList(),
        achievements: (raw['achievements'] as List? ?? []).map((e) => AchievementModel.fromJson(e)).toList(),
        eventLog: (raw['eventLog'] as List? ?? []).cast<String>(),
      );
      _lastEventHari = raw['lastEventHari'];
      _eventPeriodeIni = raw['eventPeriodeIni'] ?? 0;
      final tersimpan = (raw['saldoAwalPeriode'] ?? 0).toDouble();
      // Data lama belum menyimpan nilai ini: perkirakan dari saldo awal - beban wajib.
      final perkiraan = _state.saldoAwal - totalBebanWajib;
      _saldoAwalPeriode = tersimpan > 0
          ? tersimpan
          : (perkiraan > 0 ? perkiraan : _state.saldo);
    }
    _ewsLevelShown = 0;
    _checkEarlyWarningSystem(_state.saldo, silent: true);
    notifyListeners();
  }

  Future<void> _persist() async {
    if (_userId == null) return;
    await _storage.saveSimulation(_userId!, {
      'status': _state.status.name,
      'currentDay': _state.currentDay,
      'currentPeriod': _state.currentPeriod,
      'totalHari': _state.totalHari,
      'saldo': _state.saldo,
      'saldoAwal': _state.saldoAwal,
      'periode': _state.periode?.name,
      'periodeHari': _state.periodeHari,
      'startDate': _state.startDate?.toIso8601String(),
      'bebanWajib': _state.bebanWajib.map((e) => e.toJson()).toList(),
      'targets': _state.targets.map((e) => e.toJson()).toList(),
      'transaksiList': _state.transaksiList.map((e) => e.toJson()).toList(),
      'achievements': _state.achievements.map((e) => e.toJson()).toList(),
      'eventLog': _state.eventLog,
      'lastEventHari': _lastEventHari,
      'eventPeriodeIni': _eventPeriodeIni,
      'saldoAwalPeriode': _saldoAwalPeriode,
    });
  }

  // ============================================================
  // ==================== SETUP & DRAFT =========================
  // ============================================================
  void startSetup() {
    _state = _state.copyWith(status: SimulationStatus.setup);
    notifyListeners();
  }

  void addDraftBeban(String nama, double jumlah) {
    _draftBebanWajib.add(BebanWajibModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      nama: nama,
      jumlah: jumlah,
    ));
    notifyListeners();
  }

  void removeDraftBeban(String id) {
    _draftBebanWajib.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  void addDraftTarget({
    required String nama,
    required String iconKey,
    required DateTime tanggalMulai,
    required DateTime tanggalSelesai,
    required double jumlahTarget,
  }) {
    _draftTargets.add(TargetModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      nama: nama,
      iconKey: iconKey,
      tanggalMulai: tanggalMulai,
      tanggalSelesai: tanggalSelesai,
      jumlahTarget: jumlahTarget,
    ));
    notifyListeners();
  }

  void removeDraftTarget(String id) {
    _draftTargets.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  void clearDraft() {
    _draftBebanWajib = [];
    _draftTargets = [];
    notifyListeners();
  }

  Future<void> finishSetup({
    required PeriodeType periode,
    required int periodeHari,
    required double saldoAwal,
  }) async {
    final totalBeban = _draftBebanWajib.fold<double>(0, (s, b) => s + b.jumlah);
    final saldoSetelahBeban = saldoAwal - totalBeban;

    _state = _state.copyWith(
      status: SimulationStatus.running,
      saldoAwal: saldoAwal,
      saldo: saldoSetelahBeban < 0 ? 0 : saldoSetelahBeban,
      currentDay: 0,
      currentPeriod: 1,
      totalHari: 0,
      periode: periode,
      periodeHari: periodeHari,
      startDate: DateTime.now(),
      bebanWajib: List.from(_draftBebanWajib),
      targets: List.from(_draftTargets),
      transaksiList: [],
      achievements: AchievementData.defaultList(),
      eventLog: [],
    );
    _lastEventHari = null;
    _eventPeriodeIni = 0;
    _saldoAwalPeriode = _state.saldo;
    _ewsLevelShown = 0;

    final trxBeban = TransaksiModel(
      id: 'beban_periode_1_${DateTime.now().millisecondsSinceEpoch}',
      keterangan: 'Beban wajib periode 1',
      jumlah: totalBeban,
      isPemasukan: false,
      hariKe: 0,
      tanggal: _state.currentRealDate,
      kategori: 'Beban Wajib',
    );
    _state = _state.copyWith(transaksiList: [trxBeban]);
    _checkAchievements();

    _draftBebanWajib = [];
    _draftTargets = [];
    await _persist();
    notifyListeners();
  }

  // ============================================================
  // ==================== TRANSAKSI =============================
  // ============================================================
  Future<bool> tambahTransaksi({
    required String keterangan,
    required double jumlah,
    required bool isPemasukan,
    required String kategori,
  }) async {
    if (!isPemasukan && jumlah > _state.saldo) return false;

    final trx = TransaksiModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      keterangan: keterangan,
      jumlah: jumlah,
      isPemasukan: isPemasukan,
      hariKe: _state.totalHari,
      tanggal: _state.currentRealDate,
      kategori: kategori,
    );

    final newSaldo = isPemasukan ? _state.saldo + jumlah : _state.saldo - jumlah;
    final newList = List<TransaksiModel>.from(_state.transaksiList)..add(trx);

    _state = _state.copyWith(saldo: newSaldo, transaksiList: newList);
    _checkAchievements();
    _checkEarlyWarningSystem(newSaldo);

    await _persist();
    notifyListeners();
    return true;
  }

  Future<void> hapusTransaksi(String id) async {
    final trx = _state.transaksiList.firstWhere(
      (t) => t.id == id,
      orElse: () => TransaksiModel(id: '', keterangan: '', jumlah: 0, isPemasukan: false, hariKe: 0, tanggal: DateTime.now()),
    );
    if (trx.id.isEmpty) return;
    if (trx.keterangan.startsWith('Beban wajib periode')) return;
    if (trx.keterangan.startsWith('Event:')) return;

    final newSaldo = trx.isPemasukan ? _state.saldo - trx.jumlah : _state.saldo + trx.jumlah;
    final newList = _state.transaksiList.where((t) => t.id != id).toList();

    _state = _state.copyWith(saldo: newSaldo, transaksiList: newList);
    _checkEarlyWarningSystem(newSaldo);
    await _persist();
    notifyListeners();
  }

  // ============================================================
  // ==================== MAJU HARI =============================
  // ============================================================
  Future<RandomEvent?> majuHari() async {
    if (!isRunning) return null;

    final periodeHari = _state.periodeHari ?? 30;
    final newDay = _state.currentDay + 1;
    final newTotal = _state.totalHari + 1;
    final periodeBaru = newDay >= periodeHari;

    if (periodeBaru) {
      _eventPeriodeIni = 0; // periode baru, kuota event di-reset
      final newPeriod = _state.currentPeriod + 1;
      final totalBeban = totalBebanWajib;
      final saldoSisa = _state.saldo; // sisa periode lalu = tambahan (carry-over)
      final pemasukanBaru = _state.saldoAwal; // saldo awal masuk lagi tiap periode
      final saldoSetelahBeban = saldoSisa + pemasukanBaru - totalBeban;

      if (_state.totalPengeluaran <= (_state.saldoAwal * 0.8)) {
        _unlockAchievement('disiplin');
      }

      _state = _state.copyWith(
        currentDay: 0,
        currentPeriod: newPeriod,
        totalHari: newTotal,
        saldo: saldoSetelahBeban < 0 ? 0 : saldoSetelahBeban,
      );

      if (saldoSisa > 0) _unlockAchievement('survive_30');

      // Anggaran periode baru = saldo setelah beban wajib dipotong
      _saldoAwalPeriode = _state.saldo;
      _carryOver = saldoSisa;
      _ewsLevelShown = 0;

      final trxMasuk = TransaksiModel(
        id: 'masuk_periode_${newPeriod}_${DateTime.now().millisecondsSinceEpoch}',
        keterangan: 'Saldo awal periode $newPeriod',
        jumlah: pemasukanBaru,
        isPemasukan: true,
        hariKe: newTotal,
        tanggal: _state.currentRealDate,
        kategori: 'Pemasukan',
      );
      final trxBeban = TransaksiModel(
        id: 'beban_periode_${newPeriod}_${DateTime.now().millisecondsSinceEpoch}',
        keterangan: 'Beban wajib periode $newPeriod',
        jumlah: totalBeban,
        isPemasukan: false,
        hariKe: newTotal,
        tanggal: _state.currentRealDate,
        kategori: 'Beban Wajib',
      );
      _state = _state.copyWith(transaksiList: [..._state.transaksiList, if (pemasukanBaru > 0) trxMasuk, trxBeban]);
    } else {
      _state = _state.copyWith(currentDay: newDay, totalHari: newTotal);
    }

    _checkAchievements();
    _checkEarlyWarningSystem(_state.saldo);

    final event = EventData.rollEvent(
      hariSejakEventTerakhir:
          _lastEventHari == null ? null : newTotal - _lastEventHari!,
      eventPeriodeIni: _eventPeriodeIni,
    );
    if (event != null) {
      _pendingEvent = event;
      _lastEventHari = newTotal;
      _eventPeriodeIni++;
    }

    await _persist();
    notifyListeners();
    return event;
  }

  void clearPendingEvent() => _pendingEvent = null;

  // ============================================================
  // ==================== HANDLE EVENT ==========================
  // ============================================================
  Future<bool> terimaEvent(String sumber) async {
    if (_pendingEvent == null) return false;
    final event = _pendingEvent!;

    if (event.tipe == EventTipe.pemasukan && event.hadiah != null) {
      final trx = TransaksiModel(
        id: 'event_${event.id}_${DateTime.now().millisecondsSinceEpoch}',
        keterangan: 'Event: ${event.judul}',
        jumlah: event.hadiah!,
        isPemasukan: true,
        hariKe: _state.totalHari,
        tanggal: _state.currentRealDate,
        kategori: 'Event',
      );
      _state = _state.copyWith(saldo: _state.saldo + event.hadiah!, transaksiList: [..._state.transaksiList, trx], eventLog: [..._state.eventLog, event.id]);
    } else if (event.biaya > 0) {
      if (sumber == 'saldo') {
        if (event.biaya > _state.saldo) return false;
        final trx = TransaksiModel(
          id: 'event_${event.id}_${DateTime.now().millisecondsSinceEpoch}',
          keterangan: 'Event: ${event.judul}',
          jumlah: event.biaya,
          isPemasukan: false,
          hariKe: _state.totalHari,
          tanggal: _state.currentRealDate,
          kategori: 'Event',
        );
        _state = _state.copyWith(saldo: _state.saldo - event.biaya, transaksiList: [..._state.transaksiList, trx], eventLog: [..._state.eventLog, event.id]);
      } else if (sumber == 'dana_darurat') {
        final danaTargetIdx = _state.targets.indexWhere((t) => t.iconKey == 'shield' || t.nama.toLowerCase().contains('darurat'));
        if (danaTargetIdx == -1) return false;
        final dana = _state.targets[danaTargetIdx];
        if (event.biaya > dana.jumlahTerkumpul) return false;

        final newTargets = List<TargetModel>.from(_state.targets);
        newTargets[danaTargetIdx] = TargetModel(
          id: dana.id, nama: dana.nama, iconKey: dana.iconKey, tanggalMulai: dana.tanggalMulai, tanggalSelesai: dana.tanggalSelesai, jumlahTarget: dana.jumlahTarget, jumlahTerkumpul: dana.jumlahTerkumpul - event.biaya,
        );
        _state = _state.copyWith(targets: newTargets, eventLog: [..._state.eventLog, event.id]);
      }
    }

    _pendingEvent = null;
    _checkAchievements();
    _checkEarlyWarningSystem(_state.saldo);
    await _persist();
    notifyListeners();
    return true;
  }

  /// Memilih alternatif (pengganti "tolak"). TIDAK memotong saldo.
  /// Mengembalikan event yang diambil keputusannya untuk ditampilkan sebagai notifikasi.
  Future<RandomEvent?> tolakEvent() async {
    if (_pendingEvent == null) return null;
    final event = _pendingEvent!;

    _state = _state.copyWith(
      eventLog: [..._state.eventLog, '${event.id}_ditolak'],
    );

    _pendingEvent = null;
    _checkEarlyWarningSystem(_state.saldo);
    await _persist();
    notifyListeners();
    return event;
  }

  // ============================================================
  // ==================== ACHIEVEMENT ===========================
  // ============================================================
  void _checkAchievements() {
    if (_state.status == SimulationStatus.running) _unlockAchievement('start_sim');
    if (_state.totalHari >= 30 && _state.saldo > 0) _unlockAchievement('survive_30');

    if (_state.targets.isNotEmpty) {
      final totalTarget = _state.targets.fold<double>(0, (s, t) => s + t.jumlahTarget);
      final totalTerkumpul = _state.targets.fold<double>(0, (s, t) => s + t.jumlahTerkumpul);
      if (totalTarget > 0 && (totalTerkumpul / totalTarget) >= 0.5) _unlockAchievement('hemat_50');
    }

    final danaDarurat = _state.targets.where((t) => t.iconKey == 'shield' || t.nama.toLowerCase().contains('darurat')).fold<double>(0, (s, t) => s + t.jumlahTerkumpul);
    if (danaDarurat >= 500000) _unlockAchievement('dana_aman');
  }

  void _unlockAchievement(String id) {
    final idx = _state.achievements.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    if (_state.achievements[idx].unlocked) return;

    final newList = List<AchievementModel>.from(_state.achievements);
    final unlocked = newList[idx].copyWith(unlocked: true, unlockedAt: DateTime.now());
    newList[idx] = unlocked;

    _state = _state.copyWith(achievements: newList);
    _newAchievements.add(unlocked);
    notifyListeners();
  }

  void clearNewAchievements() {
    _newAchievements.clear();
    notifyListeners();
  }

  // ============================================================
  // ==================== NABUNG / AMBIL (SINKRON TRANSAKSI) ====
  // ============================================================
  Future<bool> nabungTarget(String targetId, double jumlah) async {
    if (jumlah > _state.saldo) return false;

    final target = _state.targets.firstWhere((t) => t.id == targetId);

    final newTargets = _state.targets.map((t) {
      if (t.id == targetId) {
        return TargetModel(id: t.id, nama: t.nama, iconKey: t.iconKey, tanggalMulai: t.tanggalMulai, tanggalSelesai: t.tanggalSelesai, jumlahTarget: t.jumlahTarget, jumlahTerkumpul: t.jumlahTerkumpul + jumlah);
      }
      return t;
    }).toList();

    final trx = TransaksiModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      keterangan: 'Menabung: ${target.nama}',
      jumlah: jumlah,
      isPemasukan: false,
      hariKe: _state.totalHari,
      tanggal: _state.currentRealDate,
      kategori: 'Tabungan',
    );

    _state = _state.copyWith(
        saldo: _state.saldo - jumlah, 
        targets: newTargets, 
        transaksiList: [..._state.transaksiList, trx]
    );
    
    _checkAchievements();
    _checkEarlyWarningSystem(_state.saldo);
    await _persist();
    notifyListeners();
    return true;
  }

  Future<bool> ambilDariTarget(String targetId, double jumlah) async {
    final target = _state.targets.firstWhere((t) => t.id == targetId);
    if (jumlah > target.jumlahTerkumpul) return false;

    final newTargets = _state.targets.map((t) {
      if (t.id == targetId) {
        return TargetModel(id: t.id, nama: t.nama, iconKey: t.iconKey, tanggalMulai: t.tanggalMulai, tanggalSelesai: t.tanggalSelesai, jumlahTarget: t.jumlahTarget, jumlahTerkumpul: t.jumlahTerkumpul - jumlah);
      }
      return t;
    }).toList();

    final trx = TransaksiModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      keterangan: 'Tarik Tabungan: ${target.nama}',
      jumlah: jumlah,
      isPemasukan: true,
      hariKe: _state.totalHari,
      tanggal: _state.currentRealDate,
      kategori: 'Tarik Tabungan',
    );

    _state = _state.copyWith(
        saldo: _state.saldo + jumlah, 
        targets: newTargets, 
        transaksiList: [..._state.transaksiList, trx]
    );

    _checkEarlyWarningSystem(_state.saldo);
    await _persist();
    notifyListeners();
    return true;
  }

  // ============================================================
  // ==================== EWS / RESET ===========================
  // ============================================================
  /// Menghitung level peringatan saldo untuk periode berjalan.
  ///
  /// Jatah per hari = anggaran periode / jumlah hari periode.
  /// - Alert 1: saldo di bawah saldo ideal hari ini (anggaran - jatah x hari berjalan)
  /// - Alert 2: saldo tersisa <= 50% dari anggaran periode
  /// - Alert 3: saldo tersisa <= 25% dari anggaran periode (peringatan terakhir)
  EwsResult _evaluasiEws() {
    const aman = EwsResult(0, '', '');
    final periodeHari = _state.periodeHari ?? 30;
    final base = _saldoAwalPeriode;
    if (!isRunning || base <= 0 || periodeHari <= 0) return aman;

    final saldo = _state.saldo;
    final jatahHarian = base / periodeHari;
    final hariBerjalan = _state.currentDay + 1; // hari ke-n dalam periode
    final sisaHari = (periodeHari - hariBerjalan).clamp(0, periodeHari).toInt();
    final saldoIdeal = (base - jatahHarian * hariBerjalan).clamp(0.0, base).toDouble();
    final catatan = _carryOver > 0 ? ' (sudah termasuk sisa periode lalu ${Fmt.rp(_carryOver)})' : '';
    final persen = (saldo / base * 100).clamp(0, 100).toStringAsFixed(0);

    // Uang yang dipindah ke tabungan target bukan pemborosan: jangan dihitung
    // sebagai pengeluaran saat menilai kecepatan belanja.
    final awalPeriodeHari = _state.totalHari - _state.currentDay;
    final tabungan = _state.transaksiList
        .where((t) => !t.isPemasukan && t.kategori == 'Tabungan' && t.hariKe >= awalPeriodeHari)
        .fold(0.0, (a, t) => a + t.jumlah);

    if (saldo <= base * 0.25) {
      return EwsResult(
        3,
        saldo <= 0 ? 'Peringatan Terakhir: Saldo Habis' : 'Peringatan Terakhir: Saldo Tinggal 25%',
        saldo <= 0
            ? 'Saldo kamu habis padahal masih ada $sisaHari hari di periode ini. Coba ambil dari tabungan target atau pakai Dana Darurat, dan hentikan semua pengeluaran non-esensial.'
            : 'Saldo tinggal ${Fmt.rp(saldo)} ($persen% dari anggaran periode ${Fmt.rp(base)}$catatan) dengan sisa $sisaHari hari. Tahan semua pengeluaran non-esensial dan siapkan Dana Darurat.',
      );
    }
    if (saldo <= base * 0.5) {
      return EwsResult(
        2,
        'Peringatan 2: Saldo Tersisa 50%',
        'Saldo tinggal ${Fmt.rp(saldo)} ($persen% dari anggaran periode ${Fmt.rp(base)}$catatan) dan masih ada $sisaHari hari lagi. Mulai prioritaskan kebutuhan penting.',
      );
    }
    if (saldo + tabungan < saldoIdeal) {
      return EwsResult(
        1,
        'Peringatan 1: Pengeluaran di Atas Jatah',
        'Jatah per hari kamu ${Fmt.rp(jatahHarian)} (anggaran ${Fmt.rp(base)}$catatan dibagi $periodeHari hari). Di hari ke-$hariBerjalan saldo idealnya sekitar ${Fmt.rp(saldoIdeal)}, tapi sekarang ${Fmt.rp(saldo)}. Kurangi pengeluaran agar cukup sampai akhir periode.',
      );
    }
    return aman;
  }

  /// Memeriksa peringatan. Setiap level hanya muncul 1x per periode
  /// (muncul lagi jika saldo sempat pulih lalu turun kembali).
  /// [silent] = true untuk memuat data tanpa memunculkan dialog.
  void _checkEarlyWarningSystem(double currentSaldo, {bool silent = false}) {
    final hasil = _evaluasiEws();

    if (hasil.level < _ewsLevelShown) _ewsLevelShown = hasil.level; // saldo pulih
    if (hasil.level > _ewsLevelShown) {
      _ewsLevelShown = hasil.level;
      if (!silent) {
        _ewsLevel = hasil.level;
        _ewsTitle = hasil.title;
        _ewsMessage = hasil.message;
      }
    }
  }

  /// Status peringatan saat ini (live). Level 0 = aman -> chip hilang.
  EwsResult get ewsStatus => _evaluasiEws();

  void clearEwsMessage() {
    _ewsMessage = null;
    _ewsTitle = null;
    _ewsLevel = 0;
    notifyListeners();
  }

  void clearMemory() {
    _state = SimulationState();
    _draftBebanWajib = [];
    _draftTargets = [];
    _newAchievements.clear();
    _pendingEvent = null;
    _lastEventHari = null;
    _eventPeriodeIni = 0;
    _ewsMessage = null;
    _ewsTitle = null;
    _ewsLevel = 0;
    _ewsLevelShown = 0;
    _saldoAwalPeriode = 0;
    _carryOver = 0;
    _userId = null;
    notifyListeners();
  }

  Future<void> reset() async {
    if (_userId == null) return;
    await _storage.clearSimulation(_userId!);
    _state = SimulationState();
    _draftBebanWajib = [];
    _draftTargets = [];
    _newAchievements.clear();
    _pendingEvent = null;
    _lastEventHari = null;
    _eventPeriodeIni = 0;
    _ewsMessage = null;
    _ewsTitle = null;
    _ewsLevel = 0;
    _ewsLevelShown = 0;
    _saldoAwalPeriode = 0;
    _carryOver = 0;
    notifyListeners();
  }
}