// ====================================
// Settings DAO — CRUD pengaturan_presensi
// ====================================

import 'package:sqflite/sqflite.dart';

import '../models/pengaturan_presensi.dart';
import 'database.dart';

class SettingsDao {
  static const String _orderByLatest =
      "CASE WHEN id = 'default' THEN 1 ELSE 0 END ASC, updated_at DESC, tanggal_mulai DESC";

  /// Simpan atau update pengaturan presensi (upsert) dan bersihkan record lama/rusak
  static Future<void> save(PengaturanPresensi pengaturan) async {
    final db = await getDatabase();
    await db.transaction((txn) async {
      if (pengaturan.id != 'default') {
        await txn.delete(
          'pengaturan_presensi',
          where: "id = 'default' OR skpd_id = ''",
        );
      }
      if (pengaturan.skpdId.isNotEmpty &&
          (pengaturan.tanggalBerakhir == null ||
              pengaturan.tanggalBerakhir!.isEmpty)) {
        await txn.delete(
          'pengaturan_presensi',
          where:
              "skpd_id = ? AND id != ? AND (tanggal_berakhir IS NULL OR tanggal_berakhir = '')",
          whereArgs: [pengaturan.skpdId, pengaturan.id],
        );
      }
      await txn.insert(
        'pengaturan_presensi',
        pengaturan.toRow(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Ambil pengaturan berdasarkan SKPD ID (prioritas paling baru)
  static Future<PengaturanPresensi?> getBySkpdId(String skpdId) async {
    final db = await getDatabase();
    final rows = await db.query(
      'pengaturan_presensi',
      where: 'skpd_id = ?',
      whereArgs: [skpdId],
      orderBy: _orderByLatest,
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PengaturanPresensi.fromRow(rows.first);
  }

  /// Ambil pengaturan pertama yang tersedia (fallback, prioritas paling baru)
  static Future<PengaturanPresensi?> getFirst() async {
    final db = await getDatabase();
    final rows = await db.query(
      'pengaturan_presensi',
      orderBy: _orderByLatest,
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PengaturanPresensi.fromRow(rows.first);
  }

  /// Ambil semua pengaturan presensi yang tersedia
  static Future<List<PengaturanPresensi>> getAll() async {
    final db = await getDatabase();
    final rows = await db.query('pengaturan_presensi');
    return rows.map(PengaturanPresensi.fromRow).toList();
  }

  /// Hapus semua pengaturan
  static Future<void> clear() async {
    final db = await getDatabase();
    await db.delete('pengaturan_presensi');
  }
}
