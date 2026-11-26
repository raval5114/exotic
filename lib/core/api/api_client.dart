import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:exotic/core/env.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Base URL of the Xotic mobile API v1.
/// Override for local testing with `--dart-define=XOTIC_API_BASE=http://...`.
const String kApiBase = String.fromEnvironment(
  'XOTIC_API_BASE',
  defaultValue: '$kLegacyApi/v1',
);

/// Error returned by the API (or the network) in a user-presentable form.
class ApiException implements Exception {
  final String message;
  final String code;
  final int statusCode;
  final Map<String, dynamic> body;

  const ApiException(
    this.message, {
    this.code = 'ERROR',
    this.statusCode = 0,
    this.body = const {},
  });

  bool get isUnauthenticated => statusCode == 401;
  bool get isNetwork => code == 'NETWORK';

  @override
  String toString() => message;
}

/// Persists the login token issued by `api/login.php`.
class SessionStore {
  SessionStore._();
  static const _kToken = 'auth_token';
  static String? _cache;

  static Future<String?> token() async {
    if (_cache != null) return _cache;
    final prefs = await SharedPreferences.getInstance();
    _cache = prefs.getString(_kToken);
    return _cache;
  }

  static Future<void> saveToken(String? token) async {
    if (token == null || token.isEmpty) return;
    _cache = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
  }

  /// Token received at password login, kept in memory until OTP is verified.
  static String? _pending;
  static void setPending(String? token) => _pending = token;
  static bool get hasPending => (_pending ?? '').isNotEmpty;
  static String? get pendingToken => _pending;

  /// Called once the login (incl. OTP) is complete.
  static Future<void> commitPending() async {
    final t = _pending;
    _pending = null;
    if (t != null && t.isNotEmpty) await saveToken(t);
  }

  /// Headers for the older customer endpoints (api/cart, api/customers, …).
  static Future<Map<String, String>> authHeaders() async {
    final t = await token();
    if (t == null || t.isEmpty) return const {};
    return {'Authorization': 'Bearer $t', 'X-Auth-Token': t};
  }

  static Future<void> clear() async {
    _cache = null;
    _pending = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
  }
}

/// Small JSON client for `/api/v1/*`.
/// Every response has the shape `{success, message, data, error_code}`.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  final http.Client _http = http.Client();
  static const _timeout = Duration(seconds: 30);

  Future<Map<String, String>> _headers([String? tokenOverride]) async {
    final token = tokenOverride ?? await SessionStore.token();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) ...{
        'Authorization': 'Bearer $token',
        'X-Auth-Token': token,
      },
    };
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final q = query?.map((k, v) => MapEntry(k, '$v'));
    return Uri.parse('$kApiBase/$path').replace(queryParameters: q);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    return _send(() async => _http.get(_uri(path, query), headers: await _headers()));
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? tokenOverride,
  }) async {
    return _send(
      () async => _http.post(
        _uri(path),
        headers: await _headers(tokenOverride),
        body: jsonEncode(body ?? const {}),
      ),
    );
  }

  /// Returns the full decoded body when `success == true`, throws [ApiException] otherwise.
  Future<Map<String, dynamic>> _send(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      res = await call().timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        'The request took too long. Please check your internet and try again.',
        code: 'NETWORK',
      );
    } on SocketException {
      throw const ApiException(
        'No internet connection. Please check your network and try again.',
        code: 'NETWORK',
      );
    } on http.ClientException {
      throw const ApiException(
        'Unable to reach Xotic. Please try again.',
        code: 'NETWORK',
      );
    }

    Map<String, dynamic>? body;
    try {
      final decoded = decodeJsonLenient(res.body);
      body = decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    } catch (_) {
      final raw = res.body.trim();
      final startIndex = raw.indexOf('{');
      final endIndex = raw.lastIndexOf('}');
      if (startIndex != -1 && endIndex != -1 && endIndex > startIndex) {
        try {
          final jsonSub = raw.substring(startIndex, endIndex + 1);
          final decoded = jsonDecode(jsonSub);
          body = decoded is Map<String, dynamic> ? decoded : {'data': decoded};
        } catch (_) {}
      }

      if (body == null) {
        debugPrint('ApiClient: non-JSON response ${res.request?.url.path} (${res.statusCode}) ${res.body.length > 300 ? res.body.substring(0, 300) : res.body}');
        throw ApiException(
          'Something went wrong. Please try again.',
          code: 'BAD_RESPONSE',
          statusCode: res.statusCode,
        );
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300 && body['success'] == true) {
      return body;
    }
    final rawBody = res.body.length > 500 ? res.body.substring(0, 500) : res.body;
    debugPrint('ApiClient ${res.request?.method} ${res.request?.url.path} -> ${res.statusCode}: $rawBody');
    throw ApiException(
      (body['message'] as String?)?.trim().isNotEmpty == true
          ? body['message'] as String
          : 'Something went wrong. Please try again.',
      code: (body['error_code'] as String?) ?? 'ERROR',
      statusCode: res.statusCode,
      body: body,
    );
  }
}

/// Safe JSON readers — the PHP API mixes strings and numbers.
double asDouble(dynamic v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

int asInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

bool asBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) return v == '1' || v.toLowerCase() == 'true';
  return false;
}

String asString(dynamic v, [String fallback = '']) {
  if (v == null) return fallback;
  return v.toString();
}

/// Decodes a JSON body even if the server printed a PHP notice/warning
/// (e.g. "<br /><b>Deprecated</b>: ...") before the actual JSON.
dynamic decodeJsonLenient(String body) {
  try {
    return jsonDecode(body);
  } on FormatException {
    final start = body.indexOf(RegExp(r'[\{\[]'));
    if (start > 0) {
      final end = body.lastIndexOf(body[start] == '{' ? '}' : ']');
      if (end > start) return jsonDecode(body.substring(start, end + 1));
    }
    rethrow;
  }
}
