import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presensi_dlh/data/remote/api_client.dart';
import 'package:presensi_dlh/services/auth_service.dart';
import 'package:presensi_dlh/services/sync/sync_presensi.dart';
import 'package:presensi_dlh/services/sync/sync_settings.dart';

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

  group('sync_settings response parser', () {
    test('parsePengaturanResponse unwraps result envelope with skpd and jadwalHarian', () {
      final parsed = parsePengaturanResponse({
        'result': {
          'id': '01a1b496-831b-7d02-a449-e59af16c1fb2',
          'skpdId': '018cc6c7-ce84-7ef7-9ee8-cbccf29fa777',
          'latitude': '-8.39265825',
          'longitude': '123.41382587',
          'radius': 101,
          'jamIstirahatMulai': '12:00:00',
          'jamIstirahatSelesai': '13:00:00',
          'jamMasuk': '08:00:00',
          'jamPulang': '16:00:00',
          'status': 10,
          'updatedAt': '2026-12-07T08:24:57.539Z',
          'skpd': {
            'id': '018cc6c7-ce84-7ef7-9ee8-cbccf29fa777',
            'nama': 'DINAS LINGKUNGAN HIDUP',
          },
          'jadwalHarian': [
            {
              'hari': 1,
              'jamMasuk': '08:00:00',
              'jamPulang': '16:00:00',
              'jamIstirahatMulai': '12:00:00',
              'jamIstirahatSelesai': '13:00:00',
              'isLibur': 0,
            },
          ],
        },
      });

      expect(parsed, isNotNull);
      expect(parsed!.id, '01a1b496-831b-7d02-a449-e59af16c1fb2');
      expect(parsed.skpdId, '018cc6c7-ce84-7ef7-9ee8-cbccf29fa777');
      expect(parsed.namaKantor, 'DINAS LINGKUNGAN HIDUP');
      expect(parsed.latitude, closeTo(-8.39265825, 1e-8));
      expect(parsed.longitude, closeTo(123.41382587, 1e-8));
      expect(parsed.radius, 101);
      expect(parsed.jadwalHarian, hasLength(1));
      expect(parsed.jadwalHarian!.first.jamIstirahatMulai, '12:00:00');
    });

    test('parsePengaturanResponse supports direct map, data envelope, and rejects null result', () {
      final fromData = parsePengaturanResponse({
        'data': {
          'id': 'peng-2',
          'skpdId': 'skpd-2',
          'latitude': '-8.39',
          'longitude': '123.41',
          'radius': 150,
        },
      });
      expect(fromData, isNotNull);
      expect(fromData!.radius, 150);

      final direct = parsePengaturanResponse({
        'id': 'peng-3',
        'skpdId': 'skpd-3',
        'latitude': -8.40,
        'longitude': 123.42,
        'radius': 200,
      });
      expect(direct, isNotNull);
      expect(direct!.id, 'peng-3');

      expect(parsePengaturanResponse({'result': null}), isNull);
      expect(parsePengaturanResponse({'unexpected': true}), isNull);
    });
  });
}
