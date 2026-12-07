import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presensi_dlh/data/remote/api_client.dart';
import 'package:presensi_dlh/services/auth_service.dart';
import 'package:presensi_dlh/services/sync/sync_presensi.dart';

void main() {
  group('AuthService response parsers', () {
    test('parsePegawaiResponse returns null on null body without throwing TypeError', () {
      expect(AuthService.parsePegawaiResponse(null), isNull);
    });

    test('parsePegawaiResponse throws FormatException on non-Map body', () {
      expect(
        () => AuthService.parsePegawaiResponse('invalid'),
        throwsA(isA<FormatException>()),
      );
    });

    test('parsePegawaiResponse parses valid pegawai object', () {
      final pegawai = AuthService.parsePegawaiResponse({
        'id': 'peg-1',
        'instansi': 'Pemkab',
        'jenisPegawai': 'PNS',
        'jenisKelamin': 'L',
        'nama': 'Budi Santoso',
        'namaTanpaGelar': 'Budi Santoso',
        'nip': '199001012015011001',
        'skpdId': 'skpd-1',
        'namaSkpd': 'DLH',
        'status': 10,
      });

      expect(pegawai, isNotNull);
      expect(pegawai!.nip, '199001012015011001');
      expect(pegawai.namaSkpd, 'DLH');
    });

    test('parseSessionListResponse and parseApiKeyListResponse support Better Auth formats', () {
      final sessionsFromArray = AuthService.parseSessionListResponse([
        {'token': 'tok-1', 'userAgent': 'Dart'},
      ]);
      expect(sessionsFromArray, hasLength(1));

      final keysFromObject = AuthService.parseApiKeyListResponse({
        'apiKeys': [
          {'id': 'key-1', 'name': 'android_123'},
        ],
      });
      expect(keysFromObject, hasLength(1));
      expect(keysFromObject.first['id'], 'key-1');
    });
  });

  group('api_client auto-logout filter', () {
    test('does not trigger auto-logout on login or password endpoints', () {
      expect(
        shouldTriggerAutoLogout(RequestOptions(path: '/auth/sign-in/username')),
        isFalse,
      );
      expect(
        shouldTriggerAutoLogout(RequestOptions(path: '/auth/change-password')),
        isFalse,
      );
      expect(
        shouldTriggerAutoLogout(RequestOptions(path: '/umum/presensi/log')),
        isTrue,
      );
    });
  });

  group('sync_presensi pagination & pegawai filter helpers', () {
    test('parsePresensiLogItems filters by pegawaiId and parses full response payload', () {
      final response = {
        'items': [
          {
            'id': '01a24f29-fa88-7510-a5f1-b33959fdf496',
            'pegawaiId': 'pegawai-a',
            'pengaturanId': 'peng-1',
            'tanggal': '2026-12-07',
            'tipe': 'masuk',
            'waktu': '2026-12-07T06:21:22.772Z',
            'latitude': '37.42199830',
            'longitude': '-122.08400000',
            'status': 11,
            'isLuarRadius': 1,
            'namaVerifikator': 'Super Admin',
          },
          {
            'id': 'd662159d-9134-4961-9470-536332c9f3ec',
            'pegawaiId': 'pegawai-b',
            'pengaturanId': 'peng-1',
            'tanggal': '2026-11-30',
            'tipe': 'pulang',
            'waktu': '2026-11-30T08:20:22.000Z',
            'latitude': '-8.39264010',
            'longitude': '123.41365118',
            'status': 11,
            'isLuarRadius': 0,
            'namaVerifikator': null,
          },
        ],
        'meta': {
          'total': 3651,
          'totalPages': 366,
          'currentPage': 1,
          'nextPage': 2,
          'prevPage': null,
          'limit': 10,
        },
      };

      final filtered = parsePresensiLogItems(response, filterPegawaiId: 'pegawai-a');
      expect(filtered, hasLength(1));
      expect(filtered.first.pegawaiId, 'pegawai-a');
      expect(filtered.first.namaVerifikator, 'Super Admin');
      expect(extractNextPage(response), 2);
      expect(extractNextPage({'meta': {'nextPage': null}}), isNull);
    });
  });
}
