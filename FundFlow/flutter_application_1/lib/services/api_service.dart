import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef Json = Map<String, dynamic>;

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  // Emulator Android: 10.0.2.2 | HP asli: IP laptop | Web: localhost
  static const String baseUrl = 'http://192.168.18.19/fundflow-api';
  static const String _tokenKey = 'api_token';

  Future<String?> _token() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_tokenKey);
  }

  Future<void> _saveToken(String? t) async {
    final p = await SharedPreferences.getInstance();
    if (t == null) {
      await p.remove(_tokenKey);
    } else {
      await p.setString(_tokenKey, t);
    }
  }

  Future<Json> _call(
    String method,
    String path, {
    Json? body,
    bool auth = true,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final t = await _token();
      if (t != null) headers['Authorization'] = 'Bearer $t';
    }
    final uri = Uri.parse('$baseUrl/$path');
    final enc = body == null ? null : jsonEncode(body);

    http.Response r;
    try {
      switch (method) {
        case 'POST':
          r = await http.post(uri, headers: headers, body: enc);
          break;
        case 'PUT':
          r = await http.put(uri, headers: headers, body: enc);
          break;
        case 'DELETE':
          r = await http.delete(uri, headers: headers);
          break;
        default:
          r = await http.get(uri, headers: headers);
      }
    } catch (_) {
      throw ApiException('Tidak bisa terhubung ke server');
    }

    Json data;
    try {
      data = jsonDecode(r.body) as Json;
    } catch (_) {
      throw ApiException('Respons server tidak valid (cek error PHP)');
    }
    if (r.statusCode >= 400) {
      throw ApiException((data['error'] ?? 'Terjadi kesalahan').toString());
    }
    return data;
  }

  Future<Json> register(String nama, String email, String password) async {
    final d = await _call('POST', 'register.php',
        body: {'nama': nama, 'email': email, 'password': password},
        auth: false);
    await _saveToken(d['token'] as String?);
    return d['user'] as Json;
  }

  Future<Json> login(String email, String password) async {
    final d = await _call('POST', 'login.php',
        body: {'email': email, 'password': password}, auth: false);
    await _saveToken(d['token'] as String?);
    return d['user'] as Json;
  }

  Future<void> logout() async {
    try {
      await _call('POST', 'logout.php');
    } catch (_) {}
    await _saveToken(null);
  }

  Future<Json?> me() async {
    if (await _token() == null) return null;
    try {
      final d = await _call('GET', 'profile.php');
      return d['user'] as Json?;
    } catch (_) {
      return null;
    }
  }

  Future<Json> updateProfile({
    String? nama,
    String? fotoBase64,
    bool hapusFoto = false,
  }) async {
    final b = <String, dynamic>{};
    if (nama != null) b['nama'] = nama;
    if (hapusFoto) {
      b['fotoBase64'] = null;
    } else if (fotoBase64 != null) {
      b['fotoBase64'] = fotoBase64;
    }
    final d = await _call('PUT', 'profile.php', body: b);
    return d['user'] as Json;
  }

  Future<Json?> getSimulation() async {
    final d = await _call('GET', 'simulation.php');
    return d['state'] as Json?;
  }

  Future<void> saveSimulation(Json state) async {
    await _call('PUT', 'simulation.php', body: {'state': state});
  }

  Future<void> resetSimulation() async {
    await _call('DELETE', 'simulation.php');
  }
}