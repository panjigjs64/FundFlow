import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class LocalStorage {
  static const String _usersKey = 'users';
  static const String _currentUserKey = 'current_user_id';
  static const String _simulationPrefix = 'simulation_'; // per user

  final ApiService _api = ApiService();

  // ====== USERS ======
  Future<List<UserModel>> getAllUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    final List decoded = jsonDecode(raw);
    return decoded.map((e) {
      return UserModel.fromJson(e);
    }).toList();
  }

  Future<void> saveAllUsers(List<UserModel> users) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(users.map((e) {
      return e.toJson();
    }).toList());
    await prefs.setString(_usersKey, raw);
  }

  Future<void> addUser(UserModel user) async {
    final users = await getAllUsers();
    users.add(user);
    await saveAllUsers(users);
  }

  Future<UserModel?> findUserByEmail(String email) async {
    final users = await getAllUsers();
    try {
      return users.firstWhere((u) {
        return u.email.toLowerCase() == email.toLowerCase();
      });
    } catch (_) {
      return null;
    }
  }

  // ====== SESSION ======
  Future<void> setCurrentUser(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserKey, userId);
  }

  Future<String?> getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currentUserKey);
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }

  // ====== SIMULATION STATE (per user) ======
  Future<Json?> getSimulation(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final serverData = await _api.getSimulation();
      if (serverData != null) {
        // Perbarui cache lokal dengan data terbaru dari server
        await prefs.setString(
          '$_simulationPrefix$userId',
          jsonEncode(serverData),
        );
      }
      return serverData;
    } catch (_) {
      // Cadangan jika offline / gagal konek ke server
      final raw = prefs.getString('$_simulationPrefix$userId');
      if (raw == null) {
        return null;
      }
      return jsonDecode(raw) as Json;
    }
  }

  Future<void> saveSimulation(String userId, Json data) async {
    final prefs = await SharedPreferences.getInstance();
    // Simpan lokal sebagai cadangan
    await prefs.setString('$_simulationPrefix$userId', jsonEncode(data));

    // Kirim ke server MySQL (dibungkus try/catch agar tidak crash saat offline)
    try {
      await _api.saveSimulation(data);
    } catch (_) {}
  }

  Future<void> clearSimulation(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_simulationPrefix$userId');

    try {
      await _api.resetSimulation();
    } catch (_) {}
  }
}