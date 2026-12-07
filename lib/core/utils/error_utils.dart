// ====================================
// Error Utilities
// ====================================

import 'package:dio/dio.dart';

/// Pesan fallback berdasarkan HTTP status code
String _httpStatusMessage(int statusCode) {
  return switch (statusCode) {
    400 => 'Permintaan tidak valid. Silakan periksa kembali data Anda.',
    401 => 'Sesi Anda telah berakhir. Silakan login kembali.',
    403 => 'Anda tidak memiliki akses untuk melakukan tindakan ini.',
    404 => 'Data yang diminta tidak ditemukan.',
    405 => 'Metode permintaan tidak didukung oleh server.',
    408 => 'Koneksi ke server timeout. Silakan coba lagi.',
    409 => 'Terjadi konflik data. Silakan coba lagi.',
    413 => 'Ukuran file terlalu besar untuk diunggah.',
    422 => 'Data yang dikirim tidak valid atau tidak lengkap.',
    429 => 'Terlalu banyak permintaan. Silakan tunggu beberapa saat.',
    >= 500 && < 600 => 'Server sedang mengalami gangguan. Silakan coba lagi nanti.',
    _ => 'Terjadi kesalahan pada server (Status: $statusCode).',
  };
}

final _upperSnakeCaseRegex = RegExp(r'^[A-Z0-9_]+$');

/// Memeriksa apakah pesan error mengandung istilah teknis/stacktrace internal
bool _isTechnicalMessage(String msg) {
  final cleanMsg = msg.toLowerCase();
  final technicalKeywords = [
    'sql',
    'postgres',
    'drizzle',
    'database',
    'syntax',
    'null pointer',
    'exception',
    'dioexception',
    'socketexception',
    'handshake',
    'typeerror',
    'type cast',
    'stacktrace',
    'prettify',
    '✖ ',
  ];

  return technicalKeywords.any((keyword) => cleanMsg.contains(keyword));
}

/// Terjemahan pesan/kode error standar Better Auth & backend ke Bahasa Indonesia
String? _translateKnownError({String? code, String? rawMessage}) {
  final normalizedCode = code?.trim().toUpperCase();
  switch (normalizedCode) {
    case 'INVALID_EMAIL_OR_PASSWORD':
    case 'INVALID_USERNAME_OR_PASSWORD':
      return 'Username/email atau password salah.';
    case 'INVALID_PASSWORD':
      return 'Password yang Anda masukkan salah.';
    case 'INVALID_OTP':
      return 'Kode OTP tidak valid atau sudah kedaluwarsa.';
    case 'OTP_EXPIRED':
      return 'Kode OTP sudah kedaluwarsa. Silakan minta ulang.';
    case 'USER_NOT_FOUND':
      return 'Akun pengguna tidak ditemukan.';
    case 'INVALID_SIGNATURE':
      return 'Tanda tangan keamanan perangkat tidak valid. Silakan login ulang.';
    case 'API_KEY_NOT_FOUND':
      return 'Kunci perangkat tidak ditemukan di server. Silakan login ulang.';
    case 'TOO_MANY_REQUESTS':
      return 'Terlalu banyak permintaan. Silakan tunggu beberapa saat.';
    case 'UNAUTHORIZED':
      return 'Sesi Anda telah berakhir. Silakan login kembali.';
    case 'FORBIDDEN':
      return 'Anda tidak memiliki akses untuk melakukan tindakan ini.';
  }

  if (rawMessage != null && rawMessage.isNotEmpty) {
    final lower = rawMessage.toLowerCase();
    if (lower.contains('invalid email or password') ||
        lower.contains('invalid username or password')) {
      return 'Username/email atau password salah.';
    }
    if (lower.contains('invalid password')) {
      return 'Password yang Anda masukkan salah.';
    }
    if (lower.contains('user not found')) {
      return 'Akun pengguna tidak ditemukan.';
    }
    if (lower.contains('invalid otp')) {
      return 'Kode OTP tidak valid.';
    }
    if (lower.contains('otp expired')) {
      return 'Kode OTP sudah kedaluwarsa.';
    }
    if (lower.contains('too many requests')) {
      return 'Terlalu banyak permintaan. Silakan tunggu beberapa saat.';
    }
  }

  return null;
}

/// Mengambil ringkasan pesan validasi dari `fieldErrors` & `formErrors` (zValidator)
String? _extractValidationDetails(Map<dynamic, dynamic> data) {
  final details = <String>[];

  final formErrors = data['formErrors'];
  if (formErrors is List) {
    for (final item in formErrors) {
      final text = item?.toString().trim() ?? '';
      if (text.isNotEmpty && !_isTechnicalMessage(text)) {
        details.add(text);
      }
    }
  }

  final fieldErrors = data['fieldErrors'];
  if (fieldErrors is Map) {
    for (final entry in fieldErrors.entries) {
      final value = entry.value;
      if (value is List) {
        for (final msg in value) {
          final text = msg?.toString().trim() ?? '';
          if (text.isNotEmpty && !_isTechnicalMessage(text)) {
            details.add(text);
          }
        }
      } else if (value != null) {
        final text = value.toString().trim();
        if (text.isNotEmpty && !_isTechnicalMessage(text)) {
          details.add(text);
        }
      }
    }
  }

  if (details.isEmpty) return null;
  return details.toSet().join('; ');
}

/// Mendapatkan pesan error yang ramah untuk user (end-user friendly) dalam Bahasa Indonesia
String getErrorMessage(dynamic error) {
  if (error == null) return 'Terjadi kesalahan yang tidak diketahui.';

  if (error is DioException) {
    if (error.response != null) {
      final statusCode = error.response!.statusCode;
      final data = error.response!.data;

      if (data is Map) {
        final rawCode = data['errorCode'] ??
            data['code'] ??
            (data['error'] is String &&
                    _upperSnakeCaseRegex.hasMatch(data['error'] as String)
                ? data['error']
                : null);
        final errorCode = rawCode?.toString();
        final rawMessage = data['message']?.toString().trim();

        // 1. Cek rincian validasi fieldErrors/formErrors dari zValidator
        final validationDetails = _extractValidationDetails(data);
        if (validationDetails != null) {
          return validationDetails;
        }

        // 2. Cek mapping errorCode atau pesan standar Better Auth
        final mapped = _translateKnownError(
          code: errorCode,
          rawMessage: rawMessage,
        );
        if (mapped != null) {
          return mapped;
        }

        // 3. Gunakan message dari server jika ramah pengguna
        if (rawMessage != null &&
            rawMessage.isNotEmpty &&
            !_isTechnicalMessage(rawMessage)) {
          return rawMessage;
        }

        // 4. Fallback `error` hanya jika bukan kode UPPER_SNAKE_CASE atau prettifyError
        final rawError = data['error']?.toString().trim();
        if (rawError != null &&
            rawError.isNotEmpty &&
            !_upperSnakeCaseRegex.hasMatch(rawError) &&
            !_isTechnicalMessage(rawError)) {
          return rawError;
        }
      } else if (data is String &&
          data.trim().isNotEmpty &&
          !_isTechnicalMessage(data)) {
        return data.trim();
      }

      if (statusCode != null) {
        return _httpStatusMessage(statusCode);
      }
    }

    // Fallback berdasarkan tipe DioException
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return 'Tidak dapat menjangkau server (timeout). Pastikan server aktif dan alamat API sesuai.';
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Koneksi ke server lambat. Silakan periksa koneksi internet Anda dan coba lagi.';
      case DioExceptionType.connectionError:
        return 'Tidak dapat terhubung ke server. Silakan periksa koneksi internet Anda.';
      case DioExceptionType.cancel:
        return 'Permintaan dibatalkan.';
      default:
        break;
    }

    return 'Terjadi masalah jaringan. Pastikan perangkat Anda terhubung ke internet.';
  }

  // Handle Exception standard
  if (error is Exception) {
    final msg = error.toString().replaceFirst('Exception: ', '').trim();
    if (msg.isEmpty) {
      return 'Terjadi kesalahan pada sistem.';
    }
    if (_isTechnicalMessage(msg)) {
      return 'Terjadi kesalahan sistem. Silakan coba lagi.';
    }
    return msg;
  }

  // Handle Error standard (sistem/runtime)
  if (error is Error) {
    return 'Terjadi kesalahan sistem. Silakan hubungi admin atau coba beberapa saat lagi.';
  }

  // Handle String
  if (error is String) {
    final trimmed = error.trim();
    if (_isTechnicalMessage(trimmed)) {
      return 'Terjadi kesalahan sistem.';
    }
    return trimmed.isNotEmpty ? trimmed : 'Terjadi kesalahan yang tidak diketahui.';
  }

  return 'Terjadi kesalahan. Silakan coba lagi.';
}

