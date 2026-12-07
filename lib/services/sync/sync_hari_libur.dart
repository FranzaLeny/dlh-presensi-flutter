import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../../data/local/hari_libur_dao.dart';
import '../../data/models/hari_libur.dart';
import '../../data/remote/api_client.dart';

/// Sinkronisasi data hari libur dari server ke SQLite lokal
Future<void> syncHariLibur() async {
  try {
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) return;

    final tahun = DateTime.now().year;
    final response = await apiClient.get(
      '/umum/presensi/hari-libur',
      queryParameters: {'tahun': tahun},
    );
    final data = response.data;
    if (data is Map && data['items'] is List) {
      final List<dynamic> items = data['items'] as List<dynamic>;
      final list = items
          .whereType<Map>()
          .map((item) => HariLibur.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      await HariLiburDao.replaceBulk(list);
    }
  } catch (err) {
    debugPrint('Gagal sync hari libur: $err');
  }
}
