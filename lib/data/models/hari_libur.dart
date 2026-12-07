// ====================================
// Model: HariLibur — Data Hari Libur
// ====================================

class HariLibur {
  final String id;
  final String tanggal; // format: YYYY-MM-DD
  final String nama;
  final String tipe; // 'libur_nasional' | 'cuti_bersama' | 'libur_jadwal'
  final String? keterangan;
  final String? dokumenUrl;
  final String? createdAt;
  final String? updatedAt;

  const HariLibur({
    required this.id,
    required this.tanggal,
    required this.nama,
    required this.tipe,
    this.keterangan,
    this.dokumenUrl,
    this.createdAt,
    this.updatedAt,
  });

  /// Dari response API (JSON camelCase)
  factory HariLibur.fromJson(Map<String, dynamic> json) {
    final rawTanggal = json['tanggal'];
    final resolvedTanggal = rawTanggal is List
        ? (rawTanggal.isNotEmpty ? rawTanggal.first.toString() : '')
        : (rawTanggal?.toString() ?? '');

    return HariLibur(
      id: json['id']?.toString() ?? '',
      tanggal: resolvedTanggal,
      nama: json['nama']?.toString() ?? '',
      tipe: json['tipe']?.toString() ?? 'libur_nasional',
      keterangan: json['keterangan']?.toString(),
      dokumenUrl: json['dokumenUrl']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  /// Dari row SQLite (snake_case)
  factory HariLibur.fromRow(Map<String, dynamic> row) {
    return HariLibur(
      id: row['id']?.toString() ?? '',
      tanggal: row['tanggal']?.toString() ?? '',
      nama: row['nama']?.toString() ?? '',
      tipe: row['tipe']?.toString() ?? 'libur_nasional',
      keterangan: row['keterangan']?.toString(),
      dokumenUrl: row['dokumen_url']?.toString(),
      createdAt: row['created_at']?.toString(),
      updatedAt: row['updated_at']?.toString(),
    );
  }

  /// Ke format SQLite (snake_case)
  Map<String, dynamic> toRow() => {
        'id': id,
        'tanggal': tanggal,
        'nama': nama,
        'tipe': tipe,
        'keterangan': keterangan,
        'dokumen_url': dokumenUrl,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}
