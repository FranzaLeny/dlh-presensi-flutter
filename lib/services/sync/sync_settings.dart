import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../data/local/settings_dao.dart';
import '../../data/models/pengaturan_presensi.dart';
import '../../data/remote/api_client.dart';
import '../auth_service.dart';
import '../time_service.dart';

/// Ekstrak objek PengaturanPresensi dari response API (mendukung wrapper `result` / `data` atau objek langsung)
PengaturanPresensi? parsePengaturanResponse(dynamic data) {
  if (data is! Map) return null;

  dynamic rawPayload = data;
  if (data.containsKey('result')) {
    rawPayload = data['result'];
  } else if (data.containsKey('data')) {
    rawPayload = data['data'];
  }

  if (rawPayload is! Map) return null;
  final map = Map<String, dynamic>.from(rawPayload);
  if (map['id'] == null && map['skpdId'] == null && map['latitude'] == null) {
    return null;
  }

  return PengaturanPresensi.fromJson(map);
}

/// Sinkronisasi pengaturan presensi dari server ke SQLite lokal
Future<void> syncSettings({String? skpdId}) async {
  try {
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) return;

    var resolvedSkpdId = skpdId;

    // Jika skpdId tidak ditentukan, coba ambil dari data pegawai
    if (resolvedSkpdId == null) {
      final pegawai = await AuthService.getPegawai();
      resolvedSkpdId = pegawai?.skpdId;
    }

    if (resolvedSkpdId == null) return;

    final response = await apiClient.get(
      '/umum/presensi/pengaturan/skpd',
      queryParameters: {'skpdId': resolvedSkpdId},
    );

    final pengaturan = parsePengaturanResponse(response.data);
    if (pengaturan != null) {
      await SettingsDao.save(pengaturan);
      await TimeService.syncTime();
    }
  } on DioException catch (err) {
    if (err.response?.statusCode == 404) {
      debugPrint('Pengaturan presensi aktif untuk SKPD belum tersedia di server (404).');
    } else {
      debugPrint('Error in syncSettings: ${err.message}');
    }
  } catch (err, stack) {
    debugPrint('Error in syncSettings: $err');
    debugPrint(stack.toString());
  }
}

/// Alias ke syncSettings agar konsisten namanya
Future<void> syncPengaturan({String? skpdId}) => syncSettings(skpdId: skpdId);
