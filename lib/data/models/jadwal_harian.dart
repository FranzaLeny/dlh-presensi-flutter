// ====================================
// Model: JadwalHarian — Jadwal Harian Fleksibel
// ====================================

import '../../core/utils/parse_utils.dart';

class JadwalHarian {
  final int hari; // 0=Minggu, 6=Sabtu
  final String jamMasuk; // format: HH:mm:ss
  final String jamPulang; // format: HH:mm:ss
  final String? jamIstirahatMulai; // format: HH:mm:ss
  final String? jamIstirahatSelesai; // format: HH:mm:ss
  final int isLibur; // 0=tidak, 1=ya

  const JadwalHarian({
    required this.hari,
    required this.jamMasuk,
    required this.jamPulang,
    this.jamIstirahatMulai,
    this.jamIstirahatSelesai,
    required this.isLibur,
  });

  /// Dari response API (JSON camelCase)
  factory JadwalHarian.fromJson(Map<String, dynamic> json) {
    return JadwalHarian(
      hari: parseInt(json['hari']),
      jamMasuk: json['jamMasuk']?.toString() ?? '08:00:00',
      jamPulang: json['jamPulang']?.toString() ?? '16:00:00',
      jamIstirahatMulai: json['jamIstirahatMulai']?.toString(),
      jamIstirahatSelesai: json['jamIstirahatSelesai']?.toString(),
      isLibur: parseInt(json['isLibur']),
    );
  }

  /// Ke format JSON camelCase
  Map<String, dynamic> toJson() {
    return {
      'hari': hari,
      'jamMasuk': jamMasuk,
      'jamPulang': jamPulang,
      'jamIstirahatMulai': jamIstirahatMulai,
      'jamIstirahatSelesai': jamIstirahatSelesai,
      'isLibur': isLibur,
    };
  }
}
