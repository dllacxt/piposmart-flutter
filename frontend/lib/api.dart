import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

class ApiError implements Exception {
  final String message;
  const ApiError(this.message);
  @override
  String toString() => message;
}

class Api {
  static const configured = String.fromEnvironment('API_URL');
  final String base = configured.isNotEmpty
      ? configured
      : kIsWeb
      ? Uri.base.origin
      : 'http://10.0.2.2:8787';
  String? token;
  VoidCallback? onExpired;
  Future<Json> call(
    String path, {
    String method = 'GET',
    Json? body,
    Map<String, String>? query,
  }) async {
    final current = token;
    try {
      final req = http.Request(
        method,
        Uri.parse('$base$path').replace(queryParameters: query),
      );
      if (current != null) req.headers['Authorization'] = 'Bearer $current';
      if (body != null) {
        req.headers['Content-Type'] = 'application/json';
        req.bodyBytes = utf8.encode(jsonEncode(body));
      }
      final response = await req
          .send()
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 204) return {};
      if (response.statusCode == 401 && current != null && token == current) {
        token = null;
        onExpired?.call();
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Json;
      if (response.statusCode >= 400)
        throw ApiError(data['error'] ?? 'Permintaan gagal.');
      return data;
    } on ApiError {
      rethrow;
    } on TimeoutException {
      throw const ApiError('Koneksi terlalu lama. Coba lagi.');
    } catch (_) {
      throw const ApiError(
        'Server tidak dapat dihubungi. Periksa koneksi dan alamat API.',
      );
    }
  }

  Future<void> login(String email, String password) async {
    final data = await call(
      '/login',
      method: 'POST',
      body: {'email': email.trim(), 'password': password},
    );
    token = data['token'];
  }

  Future<void> register(
    String name,
    String outlet,
    String email,
    String password,
  ) async {
    await call(
      '/register',
      method: 'POST',
      body: {
        'name': name.trim(),
        'outlet': outlet.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
  }

  Future<void> logout() async {
    try {
      await call('/logout', method: 'POST');
    } finally {
      token = null;
    }
  }
}
