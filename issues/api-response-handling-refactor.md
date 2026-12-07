PLAN PERBAIKAN PENANGANAN RESPONSE API - PRESENSI DLH FLUTTER

- **Domain**: mobile-client
- **Modul**: api-response-handling
- **Jenis Issue**: Refactor
- **Konteks & Masalah**: Aplikasi Flutter `presensi-dlh-flutter` mengonsumsi API dari `D:\projects\lestari-v2\backend` secara langsung tanpa mengubah kontrak backend, namun ditemukan sejumlah bug dan ketidaksesuaian pada layer service, model parsing, interceptor HTTP, serta error handling di Flutter: endpoint sesi Better Auth yang salah path (`/auth/sessions` dan `/auth/session/revoke`), crash `TypeError` saat `/auth/me/pegawai` mengembalikan `null`, unsafe cast pada seluruh model `fromJson` dan parser service, penghapusan foto/log sinkronisasi tanpa validasi key `presensi/`, error handling yang mengabaikan `errorCode`/`fieldErrors`/`formErrors` dari `zValidator` dan `AppError`, serta interceptor `401` yang membersihkan sesi secara agresif pada endpoint login/ubah password.

1. Konteks & Ruang Lingkup
- Seluruh perubahan dilakukan di `D:\projects\lestari-v2\presensi-dlh-flutter` agar sepenuhnya selaras dengan kontrak response aktual pada `D:\projects\lestari-v2\backend` (tanpa mengubah kode backend).
- Cakupan perbaikan mencakup 4 area utama:
  - Penyelarasan path endpoint dan parsing response Auth (`AuthService`, `PerangkatScreen`, `SesiAktifScreen`, `api_client.dart`).
  - Standarisasi parsing error response backend (`errorCode`, `error`, `message`, `fieldErrors`, `formErrors`, dan pesan Better Auth).
  - Null-safety, type-guard, dan penyesuaian bentuk payload pada model `fromJson` (`Pegawai`, `PengaturanPresensi`, `PresensiLog`, `PresensiAbsen`, `HariLibur`, `SyncResponse`, `PresignedPostResponse`).
  - Ketahanan sinkronisasi dan service (`sync_presensi.dart`, `sync_settings.dart`, `sync_absen.dart`, `sync_hari_libur.dart`, `absen_service.dart`, `storage_service.dart`, `time_service.dart`).

2. Target File & Referensi Baris
- Auth, Interceptor & Layar Pengaturan (`presensi-dlh-flutter`):
  - `lib/services/auth_service.dart`:
    - Baris 41-45 (`login`): akses `data['token']` tanpa guard `data is Map`
    - Baris 112-126 (`registerDeviceKey`): akses `data['key']`/`data['id']` tanpa guard `Map`, serta `catch` menimpa pesan error backend dengan teks statis
    - Baris 244-256 (`listMyApiKeys`): validasi struktur response `apiKeys` dan tipe `metadata`
    - Baris 269-284 (`listSessions`, `revokeSession`): memanggil `/auth/sessions` dan `/auth/session/revoke` (kontrak Better Auth backend: `GET /auth/list-sessions` dan `POST /auth/revoke-session`)
    - Baris 317-334 (`fetchMyPegawai`): cast paksa `final Map<String, dynamic> body = response.data` yang crash `TypeError` saat backend `GET /auth/me/pegawai` mengembalikan `null` (`auth.service.ts:11`), serta cek wrapper `data`/`result` yang tidak dipakai backend
  - `lib/presentation/screens/pengaturan/perangkat_screen.dart`: baris 123 (`item['metadata'] as Map<String, dynamic>?` perlu antisipasi jika `metadata` berbentuk JSON string)
  - `lib/data/remote/api_client.dart`: baris 54-69 (interceptor `401` langsung menghapus seluruh kredensial lokal dan memanggil `onUnauthenticated` bahkan untuk endpoint `/auth/sign-in/*` atau `/auth/change-password`)
- Error Handling (`presensi-dlh-flutter`):
  - `lib/core/utils/error_utils.dart`:
    - Baris 26-61 (`_isTechnicalMessage`): filter kata kunci teknis (`not found`, `unauthorized`, `forbidden`, `invalid signature`, dll) berisiko menyembunyikan pesan valid atau gagal memetakan kode error spesifik
    - Baris 64-93 (`getErrorMessage`): tidak membaca `errorCode`, `code`, `fieldErrors`, maupun `formErrors` dari response `AppError` / `zValidator` backend, serta fallback `data['error']` dapat menangkap string `prettifyError` multi-baris dari `zod-validator.ts:84`
    - Baris 96-100 (`connectionTimeout` / `sendTimeout` / `receiveTimeout`): ketiganya dipetakan ke pesan generik `"Koneksi ke server lambat..."`, sehingga kasus server tidak terjangkau (`connectionTimeout`, misalnya `API_URL` di `.env` tidak cocok dengan IP server) sulit didiagnosis user/developer
- Models (`presensi-dlh-flutter`):
  - `lib/data/models/presensi_log.dart`: baris 102-125 (`fromJson` melakukan unsafe cast `as String`, `(json['latitude'] as num).toDouble()`, `double.parse`, padahal di `presensi.schema.ts` kolom `waktu`, `latitude`, `longitude`, `deviceId` nullable; `isSynced` dibaca dari JSON padahal backend tidak mengirim field ini)
  - `lib/data/models/pengaturan_presensi.dart`: baris 46-73 (`fromJson` melakukan unsafe cast `as String` dan `(json['latitude'] as num).toDouble()` tanpa `parseDouble`/null guard)
  - `lib/data/models/presensi_absen.dart`: baris 33-48 (`fromJson` melakukan unsafe cast pada `id`, `skpdId`, `pegawaiId`, `tanggal`, `tipe`, `status`, padahal `POST`/`PATCH /umum/presensi/absen` mengembalikan `tanggal` sebagai `List<String>` sedangkan `GET /umum/presensi/absen/pegawai` mengembalikan `String`)
  - `lib/data/models/hari_libur.dart`: baris 27-38 (`fromJson` melakukan unsafe cast dan belum fleksibel untuk `tanggal` tunggal vs array)
  - `lib/data/models/sync_response.dart`: baris 15-50 (`SyncResponse.fromJson` dan `SyncedItem.fromJson` melakukan unsafe cast pada `id`, `status`, `unSyncedIds`)
  - `lib/data/models/presigned_post_response.dart`: baris 12-18 (`fromJson` melakukan unsafe cast `as String` tanpa fallback/validasi)
- Services & Sync (`presensi-dlh-flutter`):
  - `lib/services/sync/sync_presensi.dart`:
    - Baris 50-80 (`syncLogsBulanan`): akses `data['items']` tanpa guard `data is Map`, belum mengirim `pegawaiId` / `limit` / pagination `meta.nextPage`, serta memanggil `StorageService.deleteFile(entity: 'presensi', key: key)` berulang untuk log terverifikasi (padahal retensi storage sudah auto-delete setelah 2 minggu)
    - Baris 161-180 (`_syncLogBatch`): cast paksa `response.data as Map<String, dynamic>`, dan `unSyncedIds` dari backend (misalnya bentrok dengan `presensiAbsen`) hanya dihitung sebagai `errorCount` tanpa detail penyebab
  - `lib/services/sync/sync_settings.dart`: baris 30-38 (tidak mengecek `data is Map<String, dynamic>`, dan error `404` saat pengaturan SKPD belum aktif ditelan tanpa memberi status ke UI/state)
  - `lib/services/sync/sync_absen.dart`: baris 14-20 (tidak mengecek `data is Map` sebelum `data['items']`)
  - `lib/services/sync/sync_hari_libur.dart`: baris 18-23 (tidak mengecek `data is Map` sebelum `data['items']`)
  - `lib/services/absen_service.dart`: baris 91-96 (tidak mengecek `data is Map` sebelum `data['items']`)
  - `lib/services/storage_service.dart`: baris 32-34, 135-137, 149-151 (cast `response.data` ke `Map<String, dynamic>` tanpa guard, dead-code `body['data']`, dan cast `as String`/`as bool` tanpa null guard)
  - `lib/services/time_service.dart`: baris 37-40 (akses `data['time']` tanpa guard `data is Map` dan `DateTime.tryParse`)

3. Rencana Teknis & Implementasi
- Perbaikan Endpoint & Parsing Auth (`auth_service.dart`, `perangkat_screen.dart`, `api_client.dart`):
  - Perbaiki `AuthService.listSessions()` ke `GET /auth/list-sessions` dan `AuthService.revokeSession()` ke `POST /auth/revoke-session` sesuai spesifikasi Better Auth backend.
  - Perbaiki `AuthService.fetchMyPegawai()` dengan mengecek `if (response.data == null || response.data is! Map<String, dynamic>) return null;` serta menghapus wrapper `body['data']`/`body['result']` yang tidak pernah ada di backend, sehingga status `200` dengan body `null` tidak melempar `TypeError`.
  - Tambahkan guard `response.data is Map<String, dynamic>` pada `AuthService.login()` dan `AuthService.registerDeviceKey()`, serta pertahankan pesan error asli dari backend pada `registerDeviceKey()` menggunakan `getErrorMessage(err)` alih-alih menimpanya dengan string statis.
  - Pada `perangkat_screen.dart:123`, buat helper parsing `metadata` yang mendukung baik `Map<String, dynamic>` maupun `String` JSON (`jsonDecode` dalam `try-catch`).
  - Pada `api_client.dart:54-69`, kecualikan request publik/kredensial seperti `/auth/sign-in/` dan `/auth/change-password` dari auto-wipe kredensial dan trigger `onUnauthenticated` saat menerima `401`, agar kegagalan login atau salah password lama tidak memicu reset state sesi secara keliru.
- Perbaikan Error Parser (`error_utils.dart`):
  - Ekstrak secara terstruktur field dari response backend: `message`, `errorCode` / `code` / `error`, `fieldErrors`, dan `formErrors`.
  - Jika `fieldErrors` atau `formErrors` tersedia (HTTP `400` dari `zValidator`), rangkum pesan validasi per field yang ramah pengguna sehingga tidak tertimpa kalimat generik atau string `prettifyError`.
  - Sediakan peta translasi `errorCode` backend dan pesan umum Better Auth (`INVALID_SIGNATURE`, `API_KEY_NOT_FOUND`, `DATA_NOT_FOUND`, `DATA_LOCKED`, `TOO_MANY_REQUESTS`, `INVALID_JSON_DATA`, `Invalid email or password`, `Invalid username or password`, `Invalid OTP`) ke Bahasa Indonesia sebelum fallback ke `_httpStatusMessage(statusCode)`.
  - Pastikan fallback `data['error']` hanya dipakai jika bukan kode `UPPER_SNAKE_CASE` mentah dan bukan output multi-baris `prettifyError`.
  - Pisahkan `DioExceptionType.connectionTimeout` dari `receiveTimeout`/`sendTimeout`: tampilkan pesan jelas bahwa server tidak dapat dijangkau (misal `"Tidak dapat menjangkau server. Pastikan koneksi atau alamat server aktif."`) agar tidak membingungkan dengan koneksi lambat.
  - Di `AuthService.fetchMyPegawai()` (`auth_service.dart:317-334`), jangan menelan `DioException` (network/timeout/5xx) menjadi `return null` sehingga `login()` salah menampilkan `"Data pegawai tidak ditemukan"` saat sebenarnya terjadi timeout/error jaringan.
- Perbaikan Null-Safety & Fleksibilitas Model (`lib/data/models/*.dart`):
  - Gunakan helper `parseDouble` dan `parseInt` (dari `lib/core/utils/parse_utils.dart`) serta fallback string aman (`?.toString() ?? ''`) di `PresensiLog.fromJson`, `PengaturanPresensi.fromJson`, `PresensiAbsen.fromJson`, `HariLibur.fromJson`, `SyncResponse.fromJson`, `SyncedItem.fromJson`, dan `PresignedPostResponse.fromJson`.
  - Di `PresensiLog.fromJson`: tangani `latitude`/`longitude`/`waktu` yang bernilai `null`; ambil `namaVerifikator` dari `json['namaVerifikator'] ?? json['verifikatorUser']?['name']`; hapus ketergantungan pada field `json['isSynced']` (default `true` jika berasal dari response server via pull sync).
  - Di `PresensiAbsen.fromJson`: dukung `json['tanggal']` bertipe `String` maupun `List` (mengambil elemen pertama atau memetakan daftar tanggal via helper terpisah) agar kompatibel dengan output `groupAbsen` dari `POST`/`PATCH /umum/presensi/absen`.
- Perbaikan Guard & Ketahanan Service/Sync (`lib/services/**`):
  - Tambahkan guard `if (data is Map<String, dynamic> && data['items'] is List)` di `sync_absen.dart`, `sync_hari_libur.dart`, `sync_presensi.dart`, dan `absen_service.dart`.
  - Di `sync_presensi.dart`: hapus pemanggilan `StorageService.deleteFile` saat pull sync (biarkan lifecycle retensi storage 2 minggu menangani pembersihan foto), kirim `pegawaiId`, `limit: 200`, dan lakukan loop `meta.nextPage`.
  - Di `sync_presensi.dart:161-180`, validasi `response.data is Map<String, dynamic>` sebelum `SyncResponse.fromJson`, serta bedakan alasan `unSyncedIds` pada pesan status/log sinkronisasi agar mudah didiagnosis.
  - Di `sync_settings.dart:30-38`, validasi `data is Map<String, dynamic>` sebelum `PengaturanPresensi.fromJson`, dan tangani `404` secara eksplisit (misal tidak menelan error diam-diam bila perlu menandai zona presensi tidak aktif).
  - Di `storage_service.dart` dan `time_service.dart`, tambahkan guard `response.data is Map<String, dynamic>`, hapus dead-code `body['data']`, dan gunakan `DateTime.tryParse` di `TimeService.syncTime()`.

4. Checklist Eksekusi & Verifikasi
- [x] Perbaiki `lib/services/auth_service.dart` (`/auth/list-sessions`, `/auth/revoke-session`, guard `null` & `Map` di `fetchMyPegawai`, `login`, `registerDeviceKey`, `listMyApiKeys`), `perangkat_screen.dart`, dan filter path `401` di `lib/data/remote/api_client.dart`.
- [x] Perbaiki `lib/core/utils/error_utils.dart` untuk membaca `errorCode`, `fieldErrors`, `formErrors`, dan memetakan pesan Better Auth serta kode error backend ke Bahasa Indonesia.
- [x] Perbaiki null-safety dan kompatibilitas tipe JSON pada `presensi_log.dart`, `pengaturan_presensi.dart`, `presensi_absen.dart`, `hari_libur.dart`, `sync_response.dart`, dan `presigned_post_response.dart`.
- [x] Perbaiki type-guard `Map`/`List`, hapus `DELETE /storage/presensi` saat pull sync, tambah pagination `meta.nextPage` + `pegawaiId`, dan handling `unSyncedIds`/404 di `sync_presensi.dart`, `sync_settings.dart`, `sync_absen.dart`, `sync_hari_libur.dart`, `absen_service.dart`, `storage_service.dart`, dan `time_service.dart`.
- [x] Tambahkan unit test di `test/` untuk parsing model (`fromJson` dengan field nullable/varian tipe), `error_utils.dart` (payload `zValidator`, `AppError`, Better Auth), dan `AuthService` (mock Dio untuk `null` body `/auth/me/pegawai` serta endpoint sesi).
- [x] Jalankan `flutter analyze` (0 issues/errors) dan `flutter test` di `D:\projects\lestari-v2\presensi-dlh-flutter` hingga seluruh test lulus.
