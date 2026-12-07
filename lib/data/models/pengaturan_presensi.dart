import 'dart:convert';
import '../../core/utils/parse_utils.dart';
import 'jadwal_harian.dart';

// ====================================
// Model: PengaturanPresensi — Pengaturan per SKPD
// ====================================

/// Pengaturan presensi per SKPD (kantor)
class PengaturanPresensi {
  final String id;
  final String skpdId;
  final String? namaKantor;
  final double latitude;
  final double longitude;
  final int radius; // dalam meter
  final String jamMasuk; // format: HH:mm:ss
  final String jamIstirahatMulai;
  final String jamIstirahatSelesai;
  final String jamPulang;
  final String? tanggalMulai;
  final String? tanggalBerakhir;
  final int status;
  final String? updatedAt;
  final List<JadwalHarian>? jadwalHarian;

  const PengaturanPresensi({
    required this.id,
    required this.skpdId,
    this.namaKantor,
    required this.latitude,
    required this.longitude,
    this.radius = 100,
    this.jamMasuk = '08:00:00',
    this.jamIstirahatMulai = '12:00:00',
    this.jamIstirahatSelesai = '13:00:00',
    this.jamPulang = '16:00:00',
    this.tanggalMulai,
    this.tanggalBerakhir,
    this.status = 10,
    this.updatedAt,
    this.jadwalHarian,
  });

  /// Dari response API (JSON camelCase)
  factory PengaturanPresensi.fromJson(Map<String, dynamic> json) {
    final skpdObj = json['skpd'];
    final rawJadwal = json['jadwalHarian'];

    return PengaturanPresensi(
      id: (json['id'] ?? json['skpdId'] ?? 'default').toString(),
      skpdId: json['skpdId']?.toString() ?? '',
      namaKantor: skpdObj is Map ? skpdObj['nama']?.toString() : null,
      latitude: parseDouble(json['latitude']),
      longitude: parseDouble(json['longitude']),
      radius: parseInt(json['radius'], defaultValue: 100),
      jamMasuk: json['jamMasuk']?.toString() ?? '08:00:00',
      jamIstirahatMulai: json['jamIstirahatMulai']?.toString() ?? '12:00:00',
      jamIstirahatSelesai:
          json['jamIstirahatSelesai']?.toString() ?? '13:00:00',
      jamPulang: json['jamPulang']?.toString() ?? '16:00:00',
      tanggalMulai: json['tanggalMulai']?.toString(),
      tanggalBerakhir: json['tanggalBerakhir']?.toString(),
      status: parseInt(json['status'], defaultValue: 10),
      updatedAt: json['updatedAt']?.toString(),
      jadwalHarian: rawJadwal is List
          ? rawJadwal
              .whereType<Map>()
              .map((e) => JadwalHarian.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : null,
    );
  }

  /// Dari row SQLite (snake_case)
  factory PengaturanPresensi.fromRow(Map<String, dynamic> row) {
    return PengaturanPresensi(
      id: row['id']?.toString() ?? '',
      skpdId: row['skpd_id']?.toString() ?? '',
      namaKantor: row['nama_kantor']?.toString(),
      latitude: parseDouble(row['latitude']),
      longitude: parseDouble(row['longitude']),
      radius: parseInt(row['radius'], defaultValue: 100),
      jamMasuk: row['jam_masuk']?.toString() ?? '08:00:00',
      jamIstirahatMulai: row['jam_istirahat_mulai']?.toString() ?? '12:00:00',
      jamIstirahatSelesai: row['jam_istirahat_selesai']?.toString() ?? '13:00:00',
      jamPulang: row['jam_pulang']?.toString() ?? '16:00:00',
      tanggalMulai: row['tanggal_mulai']?.toString(),
      tanggalBerakhir: row['tanggal_berakhir']?.toString(),
      status: parseInt(row['status'], defaultValue: 10),
      updatedAt: row['updated_at']?.toString(),
      jadwalHarian: row['jadwal_harian_json'] != null
          ? (jsonDecode(row['jadwal_harian_json'] as String) as List)
              .map((e) => JadwalHarian.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
    );
  }

  /// Ke format SQLite (snake_case)
  Map<String, dynamic> toRow() => {
        'id': id,
        'skpd_id': skpdId,
        'nama_kantor': namaKantor,
        'latitude': latitude,
        'longitude': longitude,
        'radius': radius,
        'jam_masuk': jamMasuk,
        'jam_istirahat_mulai': jamIstirahatMulai,
        'jam_istirahat_selesai': jamIstirahatSelesai,
        'jam_pulang': jamPulang,
        'tanggal_mulai': tanggalMulai,
        'tanggal_berakhir': tanggalBerakhir,
        'status': status,
        'updated_at': updatedAt,
        'jadwal_harian_json': jadwalHarian != null
            ? jsonEncode(jadwalHarian!.map((e) => e.toJson()).toList())
            : null,
      };
}
