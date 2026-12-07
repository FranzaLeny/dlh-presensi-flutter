import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presensi_dlh/core/utils/error_utils.dart';

DioException _makeResponseError({
  required int statusCode,
  required dynamic data,
  String path = '/test',
}) {
  final req = RequestOptions(path: path);
  return DioException(
    requestOptions: req,
    response: Response(
      requestOptions: req,
      statusCode: statusCode,
      data: data,
    ),
    type: DioExceptionType.badResponse,
  );
}

void main() {
  group('getErrorMessage - backend error payloads', () {
    test('extracts fieldErrors and formErrors from zValidator 400 payload', () {
      final err = _makeResponseError(
        statusCode: 400,
        data: {
          'statusCode': 400,
          'errorCode': 'INVALID_JSON_DATA',
          'message': 'Gagal Membuat Absen; Pastikan Data yang Anda kirim sudah benar',
          'formErrors': ['Tanggal wajib diisi'],
          'fieldErrors': {
            'tipe': ['Pilih salah satu tipe'],
          },
          'error': '✖ Invalid input\n  → at tipe',
        },
      );

      final msg = getErrorMessage(err);
      expect(msg, contains('Tanggal wajib diisi'));
      expect(msg, contains('Pilih salah satu tipe'));
      expect(msg, isNot(contains('✖')));
    });

    test('maps Better Auth English error message to Bahasa Indonesia', () {
      final err = _makeResponseError(
        statusCode: 401,
        data: {
          'code': 'INVALID_USERNAME_OR_PASSWORD',
          'message': 'Invalid username or password',
        },
      );

      expect(getErrorMessage(err), 'Username/email atau password salah.');
    });

    test('maps INVALID_SIGNATURE errorCode to Bahasa Indonesia', () {
      final err = _makeResponseError(
        statusCode: 422,
        data: {
          'errorCode': 'INVALID_SIGNATURE',
          'message': 'Payload signature tidak valid.',
        },
      );

      expect(
        getErrorMessage(err),
        'Tanda tangan keamanan perangkat tidak valid. Silakan login ulang.',
      );
    });

    test('uses safe Indonesian message for AppError 404/422', () {
      final err = _makeResponseError(
        statusCode: 404,
        data: {
          'errorCode': 'DATA_NOT_FOUND',
          'message': 'Pengaturan Presensi tidak ditemukan.',
        },
      );

      expect(getErrorMessage(err), 'Pengaturan Presensi tidak ditemukan.');
    });

    test('ignores raw UPPER_SNAKE_CASE error code when message is missing', () {
      final err = _makeResponseError(
        statusCode: 404,
        data: {
          'error': 'NOT_FOUND',
        },
      );

      expect(getErrorMessage(err), 'Data yang diminta tidak ditemukan.');
    });

    test('distinguishes connectionTimeout from receiveTimeout', () {
      final req = RequestOptions(path: '/auth/sign-in/username');
      final connTimeout = DioException(
        requestOptions: req,
        type: DioExceptionType.connectionTimeout,
      );
      final recvTimeout = DioException(
        requestOptions: req,
        type: DioExceptionType.receiveTimeout,
      );

      expect(getErrorMessage(connTimeout), contains('Tidak dapat menjangkau server'));
      expect(getErrorMessage(recvTimeout), contains('Koneksi ke server lambat'));
    });
  });
}
