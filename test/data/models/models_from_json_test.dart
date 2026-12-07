import 'package:flutter_test/flutter_test.dart';
import 'package:presensi_dlh/data/models/hari_libur.dart';
import 'package:presensi_dlh/data/models/pengaturan_presensi.dart';
import 'package:presensi_dlh/data/models/presensi_absen.dart';
import 'package:presensi_dlh/data/models/presensi_log.dart';
import 'package:presensi_dlh/data/models/presigned_post_response.dart';
import 'package:presensi_dlh/data/models/sync_response.dart';

void main() {
  group('Model fromJson null-safety & variant shapes', () {
    test('PresensiLog.fromJson handles nullable fields and verifikatorUser relation', () {
      final log = PresensiLog.fromJson({
        'id': '01900000-0000-7000-8000-000000000001',
        'pegawaiId': '01900000-0000-7000-8000-000000000002',
        'pengaturanId': '01900000-0000-7000-8000-000000000003',
        'tanggal': '2026-12-07',
        'tipe': 'masuk',
        'waktu': null,
        'latitude': null,
        'longitude': null,
        'status': 11,
        'fotoUrl': 'presensi/u1/abc.jpg',
        'isLuarRadius': 0,
        'verifikatorUser': {'name': 'Admin DLH', 'username': 'admin'},
      });

      expect(log.latitude, 0.0);
      expect(log.longitude, 0.0);
      expect(log.waktu, '');
      expect(log.fotoUrl, isNull);
      expect(log.isSynced, isTrue);
      expect(log.namaVerifikator, 'Admin DLH');
    });

    test('PengaturanPresensi.fromJson handles numeric/string coordinates and nullables', () {
      final settings = PengaturanPresensi.fromJson({
        'id': '01900000-0000-7000-8000-000000000010',
        'skpdId': '01900000-0000-7000-8000-000000000011',
        'latitude': '-8.39252677',
        'longitude': 123.41397774,
        'radius': 150,
        'skpd': {'nama': 'Dinas Lingkungan Hidup'},
        'jadwalHarian': [
          {
            'hari': 5,
            'jamMasuk': '07:30:00',
            'jamPulang': '11:00:00',
            'jamIstirahatMulai': null,
            'jamIstirahatSelesai': null,
            'isLibur': 0,
          },
        ],
      });

      expect(settings.namaKantor, 'Dinas Lingkungan Hidup');
      expect(settings.latitude, closeTo(-8.3925, 0.001));
      expect(settings.longitude, closeTo(123.4139, 0.001));
      expect(settings.jadwalHarian, hasLength(1));
    });

    test('PresensiAbsen.fromJson and fromGroupedJson handle both String and List tanggal', () {
      final single = PresensiAbsen.fromJson({
        'id': 'abs-1',
        'skpdId': 'skpd-1',
        'pegawaiId': 'peg-1',
        'tanggal': '2026-12-07',
        'tipe': 'cuti',
        'status': 2,
      });
      expect(single.tanggal, '2026-12-07');

      final groupedPayload = {
        'id': 'abs-2',
        'skpdId': 'skpd-1',
        'pegawaiId': 'peg-1',
        'tanggal': ['2026-12-08', '2026-12-09'],
        'tipe': 'tugas',
        'status': 2,
      };
      expect(PresensiAbsen.fromJson(groupedPayload).tanggal, '2026-12-08');
      final expanded = PresensiAbsen.fromGroupedJson(groupedPayload);
      expect(expanded.map((e) => e.tanggal).toList(), ['2026-12-08', '2026-12-09']);
    });

    test('HariLibur, SyncResponse, and PresignedPostResponse handle partial/missing fields safely', () {
      final libur = HariLibur.fromJson({
        'id': 'hl-1',
        'tanggal': ['2026-12-25'],
        'nama': 'Hari Natal',
        'tipe': 'libur_nasional',
      });
      expect(libur.tanggal, '2026-12-25');

      final sync = SyncResponse.fromJson({
        'synced': [
          {'id': 'log-1', 'status': 11, 'isLuarRadius': 0, 'keterangan': null},
        ],
        'unSyncedIds': ['log-2'],
      });
      expect(sync.synced, hasLength(1));
      expect(sync.unSyncedIds, ['log-2']);

      final presigned = PresignedPostResponse.fromJson({
        'uploadUrl': 'https://upload.example',
        'publicUrl': 'https://cdn.example/file.jpg',
        'key': 'presensi/u1/file.jpg',
      });
      expect(presigned.key, 'presensi/u1/file.jpg');
    });
  });
}
