import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../../data/local/absen_dao.dart';
import '../../data/models/presensi_absen.dart';
import '../../data/remote/api_client.dart';

/// Sinkronisasi data absen pegawai dari server ke SQLite lokal
Future<void> syncAbsenPegawai() async {
  try {
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) return;

    final response = await apiClient.get('/umum/presensi/absen/pegawai');
    final data = response.data;
    if (data is Map && data['items'] is List) {
      final List<dynamic> items = data['items'] as List<dynamic>;
      final list = items
          .whereType<Map>()
          .map((item) => PresensiAbsen.fromJson(Map<String, dynamic>.from(item)))
          .toList();

      await AbsenDao.replaceBulk(list);
    }
  } catch (err) {
    debugPrint('Gagal sync absen pegawai: $err');
  }
}
