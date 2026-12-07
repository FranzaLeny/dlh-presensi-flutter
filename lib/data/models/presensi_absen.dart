import '../../core/utils/parse_utils.dart';

class PresensiAbsen {
  final String id;
  final String skpdId;
  final String pegawaiId;
  final String tanggal; // format: YYYY-MM-DD (single date per row in database)
  final String tipe; // 'cuti' | 'sakit' | 'tugas'
  final String? keterangan;
  final String? dokumenUrl;
  final int status; // 0=PENDING, 20=APPROVED, -20=REJECTED
  final String? createdAt;
  final String? updatedAt;
  final String? createdBy;
  final String? updatedBy;

  const PresensiAbsen({
    required this.id,
    required this.skpdId,
    required this.pegawaiId,
    required this.tanggal,
    required this.tipe,
    this.keterangan,
    this.dokumenUrl,
    required this.status,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
  });

  /// Dari response API (JSON camelCase)
  /// Mendukung `tanggal` berupa String (list endpoint) maupun List (detail/create/update endpoint)
  factory PresensiAbsen.fromJson(Map<String, dynamic> json) {
    final rawTanggal = json['tanggal'];
    final resolvedTanggal = rawTanggal is List
        ? (rawTanggal.isNotEmpty ? rawTanggal.first.toString() : '')
        : (rawTanggal?.toString() ?? '');

    return PresensiAbsen(
      id: json['id']?.toString() ?? '',
      skpdId: json['skpdId']?.toString() ?? '',
      pegawaiId: json['pegawaiId']?.toString() ?? '',
      tanggal: resolvedTanggal,
      tipe: json['tipe']?.toString() ?? 'cuti',
      keterangan: json['keterangan']?.toString(),
      dokumenUrl: json['dokumenUrl']?.toString(),
      status: parseInt(json['status'], defaultValue: 0),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
      createdBy: json['createdBy']?.toString(),
      updatedBy: json['updatedBy']?.toString(),
    );
  }

  /// Ekspansi objek grouped response (`tanggal: List<String>`) ke daftar PresensiAbsen
  static List<PresensiAbsen> fromGroupedJson(Map<String, dynamic> json) {
    final rawTanggal = json['tanggal'];
    if (rawTanggal is List) {
      return rawTanggal
          .map((tgl) => PresensiAbsen.fromJson({...json, 'tanggal': tgl.toString()}))
          .toList();
    }
    return [PresensiAbsen.fromJson(json)];
  }

  /// Dari row SQLite (snake_case)
  factory PresensiAbsen.fromRow(Map<String, dynamic> row) {
    return PresensiAbsen(
      id: row['id']?.toString() ?? '',
      skpdId: row['skpd_id']?.toString() ?? '',
      pegawaiId: row['pegawai_id']?.toString() ?? '',
      tanggal: row['tanggal']?.toString() ?? '',
      tipe: row['tipe']?.toString() ?? 'cuti',
      keterangan: row['keterangan']?.toString(),
      dokumenUrl: row['dokumen_url']?.toString(),
      status: parseInt(row['status'], defaultValue: 0),
      createdAt: row['created_at']?.toString(),
      updatedAt: row['updated_at']?.toString(),
      createdBy: row['created_by']?.toString(),
      updatedBy: row['updated_by']?.toString(),
    );
  }

  /// Ke format SQLite (snake_case)
  Map<String, dynamic> toRow() => {
        'id': id,
        'skpd_id': skpdId,
        'pegawai_id': pegawaiId,
        'tanggal': tanggal,
        'tipe': tipe,
        'keterangan': keterangan,
        'dokumen_url': dokumenUrl,
        'status': status,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'created_by': createdBy,
        'updated_by': updatedBy,
      };

  PresensiAbsen copyWith({
    String? id,
    String? skpdId,
    String? pegawaiId,
    String? tanggal,
    String? tipe,
    String? keterangan,
    String? dokumenUrl,
    int? status,
    String? createdAt,
    String? updatedAt,
    String? createdBy,
    String? updatedBy,
  }) {
    return PresensiAbsen(
      id: id ?? this.id,
      skpdId: skpdId ?? this.skpdId,
      pegawaiId: pegawaiId ?? this.pegawaiId,
      tanggal: tanggal ?? this.tanggal,
      tipe: tipe ?? this.tipe,
      keterangan: keterangan ?? this.keterangan,
      dokumenUrl: dokumenUrl ?? this.dokumenUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }
}
