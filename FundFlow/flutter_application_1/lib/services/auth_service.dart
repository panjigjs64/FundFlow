import '../models/user_model.dart';
import '../repositories/local_storage.dart';
import 'api_service.dart';

class AuthResult {
  final bool success;
  final String message;
  final UserModel? user;

  AuthResult({required this.success, required this.message, this.user});
}

class AuthService {
  final LocalStorage _storage = LocalStorage();
  final ApiService _api = ApiService();

  UserModel _mapToUserModel(Map<String, dynamic> data, {UserModel? fallback}) {
    return UserModel(
      id: data['id'].toString(),
      nama: data['nama'] ?? fallback?.nama ?? '',
      email: data['email'] ?? fallback?.email ?? '',
      password: '',
      institusi: fallback?.institusi,
      tingkat: fallback?.tingkat,
      tahunLulus: fallback?.tahunLulus,
      nomorTelepon: fallback?.nomorTelepon,
      fotoBase64: data['fotoBase64'],
    );
  }

  // ====== REGISTER ======
  Future<AuthResult> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    if (nama.trim().isEmpty) {
      return AuthResult(success: false, message: 'Nama tidak boleh kosong');
    }
    if (email.trim().isEmpty || !email.contains('@')) {
      return AuthResult(success: false, message: 'Email tidak valid');
    }
    if (password.length < 6) {
      return AuthResult(
          success: false, message: 'Kata sandi minimal 6 karakter');
    }

    try {
      final res = await _api.register(nama.trim(), email.trim(), password);
      final user = _mapToUserModel(res);

      // Simpan cadangan lokal
      await _storage.setCurrentUser(user.id);
      final existing = await _storage.findUserByEmail(user.email);
      if (existing == null) {
        await _storage.addUser(user);
      }

      return AuthResult(
          success: true, message: 'Registrasi berhasil', user: user);
    } on ApiException catch (e) {
      return AuthResult(success: false, message: e.message);
    } catch (_) {
      return AuthResult(
          success: false, message: 'Gagal terhubung ke server');
    }
  }

  // ====== LOGIN ======
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _api.login(email.trim(), password);
      final localUser = await _storage.findUserByEmail(email.trim());
      final user = _mapToUserModel(res, fallback: localUser);

      await _storage.setCurrentUser(user.id);
      if (localUser == null) {
        await _storage.addUser(user);
      }

      return AuthResult(success: true, message: 'Login berhasil', user: user);
    } on ApiException catch (e) {
      return AuthResult(success: false, message: e.message);
    } catch (_) {
      return AuthResult(
          success: false, message: 'Gagal terhubung ke server');
    }
  }

  // ====== LOGOUT ======
  Future<void> logout() async {
    await _api.logout();
    await _storage.clearSession();
  }

  // ====== CEK SESSION ======
  Future<UserModel?> getCurrentUser() async {
    final res = await _api.me();
    if (res == null) {
      await _storage.clearSession();
      return null;
    }

    final users = await _storage.getAllUsers();
    UserModel? localUser;
    try {
      localUser = users.firstWhere((u) => u.id == res['id'].toString());
    } catch (_) {}

    final user = _mapToUserModel(res, fallback: localUser);
    await _storage.setCurrentUser(user.id);
    return user;
  }

  // ====== UPDATE PROFIL ======
  Future<UserModel?> updateProfile({
    required String userId,
    String? nama,
    String? institusi,
    String? tingkat,
    String? tahunLulus,
    String? nomorTelepon,
    String? fotoBase64,
    bool hapusFoto = false,
  }) async {
    try {
      final res = await _api.updateProfile(
        nama: nama,
        fotoBase64: fotoBase64,
        hapusFoto: hapusFoto,
      );

      final users = await _storage.getAllUsers();
      final idx = users.indexWhere((u) => u.id == userId);
      final old = idx != -1 ? users[idx] : null;

      final updated = UserModel(
        id: res['id'].toString(),
        nama: res['nama'] ?? old?.nama ?? '',
        email: res['email'] ?? old?.email ?? '',
        password: '',
        institusi: institusi ?? old?.institusi,
        tingkat: tingkat ?? old?.tingkat,
        tahunLulus: tahunLulus ?? old?.tahunLulus,
        nomorTelepon: nomorTelepon ?? old?.nomorTelepon,
        fotoBase64: res['fotoBase64'],
      );

      if (idx != -1) {
        users[idx] = updated;
      } else {
        users.add(updated);
      }
      await _storage.saveAllUsers(users);
      return updated;
    } catch (_) {
      return null;
    }
  }
}