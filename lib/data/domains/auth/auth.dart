import 'package:exotic/core/env.dart';
import 'dart:convert';
import 'dart:io';
import 'package:exotic/utils/exception.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:flutter/material.dart';
import 'package:exotic/data/repositories/auth/auth.dart';
import 'package:exotic/core/api/api_client.dart';

class AuthService extends IAuthRepo {
  Map<String, dynamic> _decodeResponse(http.Response response) {
    final raw = response.body.trim();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'data': decoded};
    } catch (_) {
      // If the PHP backend emitted notices/warnings/HTML before the JSON payload,
      // extract the JSON object substring between { and }
      final startIndex = raw.indexOf('{');
      final endIndex = raw.lastIndexOf('}');
      if (startIndex != -1 && endIndex != -1 && endIndex > startIndex) {
        try {
          final jsonSub = raw.substring(startIndex, endIndex + 1);
          final decoded = jsonDecode(jsonSub);
          if (decoded is Map<String, dynamic>) return decoded;
          return {'data': decoded};
        } catch (_) {}
      }

      throw AuthException(
        statusCode: response.statusCode,
        message: response.statusCode >= 500
            ? 'Server error (${response.statusCode}). Please try again later.'
            : 'Invalid server response.',
        errors: const [],
      );
    }
  }

  @override
  Future<Map<String, dynamic>?> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final Uri url = Uri.parse("$kLegacyApi/login.php");

      var response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'identifier': "${email}", 'password': "${password}"}),
      );

      final decoded = _decodeResponse(response);
      if (response.statusCode == 200) {
        return decoded;
      } else {
        throw AuthException.fromJson(decoded, response.statusCode);
      }
    } catch (e) {
      debugPrint("🔴 Login error: $e");
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> registerWithDetails({
    required String firstName,
    required String lastName,
    required String username,
    required String email,
    required String mobileNumber,
    required File profilePhoto,
    required String password,
  }) async {
    try {
      final Uri url = Uri.parse("$kLegacyApi/register.php");

      final request =
          http.MultipartRequest('POST', url)
            ..fields['c_firstname'] = firstName
            ..fields['c_lastname'] = lastName
            ..fields['c_username'] = username
            ..fields['c_email'] = email
            ..fields['c_phone'] = mobileNumber
            ..fields['c_password'] = password;

      request.files.add(
        await http.MultipartFile.fromPath(
          'c_photo',
          profilePhoto.path,
          contentType: MediaType('image', 'jpeg'),
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final decoded = _decodeResponse(response);
      if (response.statusCode == 201 || response.statusCode == 200) {
        return decoded;
      } else {
        throw AuthException.fromJson(decoded, response.statusCode);
      }
    } catch (e) {
      debugPrint("🔴 Registration error: $e");
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    debugPrint("⚠️ Sign-out not yet implemented.");
    throw UnimplementedError("Sign-out is not implemented yet.");
  }

  // ── Server-side OTP (api/v1/auth/*) ────────────────────────────────────
  // The OTP is generated, sent and verified on the server; the app never sees it.
  static String _otpIdentifier = '';
  static String? lastResetToken;

  /// login = finishing a password login (a pending token exists),
  /// reset = forgot-password flow.
  static bool get isLoginOtp => SessionStore.hasPending;

  Future<int> _sendOtp(String identifier, String channel) async {
    _otpIdentifier = identifier.trim();
    try {
      await ApiClient.instance.post('auth/otp_send.php', body: {
        'identifier': _otpIdentifier,
        'channel': channel,
        'purpose': isLoginOtp ? 'login' : 'reset',
      });
      return 0;
    } on ApiException catch (e) {
      throw AuthException(statusCode: e.statusCode, message: e.message, errors: const []);
    }
  }

  @override
  Future<int> sendOtpEmail(String email) => _sendOtp(email, 'email');

  @override
  Future<int> sendOtpSms(String mobileNo) => _sendOtp(mobileNo, 'sms');

  /// Verifies the code with the server. Returns true when correct.
  Future<bool> verifyOtp(String code) async {
    final pending = SessionStore.pendingToken;
    try {
      final res = await ApiClient.instance.post(
        'auth/otp_verify.php',
        body: {
          'identifier': _otpIdentifier,
          'code': code,
          'purpose': isLoginOtp ? 'login' : 'reset',
        },
        tokenOverride: pending,
      );
      final data = (res['data'] as Map?) ?? {};
      lastResetToken = data['reset_token'] as String?;
      return true;
    } on ApiException catch (e) {
      if (e.code == 'INVALID_OTP') return false;
      throw AuthException(statusCode: e.statusCode, message: e.message, errors: const []);
    }
  }

  /// Sets a new password after a verified forgot-password OTP.
  Future<String> resetPassword(String newPassword) async {
    final t = lastResetToken;
    if (t == null) {
      throw AuthException(statusCode: 422, message: 'Please verify the OTP again.', errors: const []);
    }
    try {
      final res = await ApiClient.instance.post('auth/reset_password.php', body: {
        'reset_token': t,
        'password': newPassword,
      });
      lastResetToken = null;
      return (res['message'] as String?) ?? 'Password updated';
    } on ApiException catch (e) {
      throw AuthException(statusCode: e.statusCode, message: e.message, errors: const []);
    }
  }

  @override
  Future<bool> updateUser({
    required String cId,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    File? profilePhoto,
  }) async {
    try {
      final Uri url = Uri.parse(
        "$kLegacyApi/customers/customer_update.php",
      );

      final request =
          http.MultipartRequest('POST', url)
            ..fields['c_id'] = cId
            ..fields['c_firstname'] = firstName
            ..fields['c_lastname'] = lastName
            ..fields['c_email'] = email
            ..fields['c_phone'] = phone;

      if (profilePhoto != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'c_photo',
            profilePhoto.path,
            contentType: MediaType('image', 'jpeg'),
          ),
        );
      }

      request.headers.addAll(await SessionStore.authHeaders());
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final decoded = _decodeResponse(response);
        return (decoded['status'] == true || decoded['status'] == 'success');
      } else {
        return false;
      }
    } catch (e) {
      debugPrint("🔴 Update User error: $e");
      return false;
    }
  }
}
