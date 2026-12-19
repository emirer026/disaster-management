import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_secrets.dart';

/// Sunucudan gelen hata. message kullanıcıya gösterilebilecek Türkçe metindir.
class ApiException implements Exception {
  const ApiException(this.message, {this.status});

  final String message;
  final int? status;

  /// Sunucuya hiç ulaşılamadı mı?
  bool get offline => status == null;

  @override
  String toString() => message;
}

/// DIS MAN API ile konuşan küçük istemci.
///
/// Sunucu adresi:
/// - Chrome ve Windows: http://127.0.0.1:8000
/// - Android emülatörü: http://10.0.2.2:8000 (bilgisayarın kendisi)
/// - Gerçek telefon: bilgisayarın ağ adresi, çalıştırırken verilir:
///   flutter run --dart-define=API_URL=http://192.168.1.20:8000
class Api {
  static const String _override = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  static const Duration _timeout = Duration(seconds: 12);

  static Map<String, String> get _headers => {
        'X-API-KEY': apiKey,
        'Content-Type': 'application/json; charset=utf-8',
      };

  static Future<dynamic> get(String path) =>
      _send(() => http.get(Uri.parse('$baseUrl$path'), headers: _headers));

  static Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _send(() => http.post(
        Uri.parse('$baseUrl$path'),
        headers: _headers,
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ));

  /// Sunucu açık mı, veritabanı bağlı mı?
  static Future<String?> healthProblem() async {
    try {
      final r = await http.get(Uri.parse('$baseUrl/health')).timeout(const Duration(seconds: 4));
      final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      if (data['database'] != 'ok') return 'Sunucu açık ama veritabanına bağlanamıyor.';
      return null;
    } catch (_) {
      return 'Sunucuya ulaşılamıyor ($baseUrl).';
    }
  }

  static Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('Sunucu cevap vermedi. Biraz sonra tekrar dene.');
    } catch (_) {
      throw ApiException('Sunucuya ulaşılamıyor. API çalışıyor mu? ($baseUrl)');
    }
    final text = utf8.decode(response.bodyBytes);
    dynamic data;
    if (text.isNotEmpty) {
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return data;
    throw ApiException(_errorText(response.statusCode, data), status: response.statusCode);
  }

  static String _errorText(int status, dynamic data) {
    final detail = data is Map ? data['detail'] : null;
    if (detail is String && detail.isNotEmpty) {
      if (detail == 'Incorrect API Key.') {
        return 'Uygulamadaki API anahtarı sunucudakiyle aynı değil (api_secrets.dart).';
      }
      return detail;
    }
    if (detail is List && detail.isNotEmpty) {
      // Pydantic doğrulama hatası: alan adını Türkçeye çevir.
      final first = detail.first;
      final loc = first is Map ? (first['loc'] as List?)?.last : null;
      return switch (loc) {
        'password' => 'Şifre en az 6 karakter olmalı.',
        'username' => 'Adını yaz.',
        'phone' => 'Geçerli bir telefon numarası yaz.',
        _ => 'Girilen bilgilerden biri geçersiz.',
      };
    }
    if (status >= 500) return 'Sunucuda bir hata oluştu ($status).';
    return 'İstek başarısız oldu ($status).';
  }
}
