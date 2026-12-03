// lib/models/tukar_jadwal_model.dart
class JadwalRef {
  final String tanggal;
  final String? shift;
  final String? karyawan;

  /// Dikirim backend di `formatTukarJadwal()`. Dipakai untuk menentukan
  /// "ini pengajuan saya sendiri" — sebelumnya dicocokkan lewat NAMA,
  /// yang bisa salah untuk dua karyawan bernama sama persis.
  final int? karyawanId;

  JadwalRef({
    required this.tanggal,
    this.shift,
    this.karyawan,
    this.karyawanId,
  });

  factory JadwalRef.fromJson(Map<String, dynamic> json) {
    return JadwalRef(
      tanggal: json['tanggal'] ?? '-',
      shift: json['shift'],
      karyawan: json['karyawan'],
      karyawanId: json['karyawan_id'],
    );
  }
}

class TukarJadwalItem {
  final int id;
  final String mode; // 'tukar' | 'pindah'
  final String status;
  final String alasan;
  final JadwalRef jadwalAsal;
  final JadwalRef? jadwalTujuan;
  final String? tanggalBaru;
  final String? catatanPenolakanRekan;
  final String? catatanApproval;
  final String diajukanAt;

  /// Pengajuan ini sudah tidak bisa diproses: tanggalnya tiba atau lewat
  /// sementara statusnya masih pending (tenggat H-1, backend fase 105).
  ///
  /// Dihitung backend, bukan di sini — aturannya hidup di
  /// TukarJadwal::lewatTenggat() dan menyalinnya ke Dart berarti dua
  /// tempat yang harus ikut berubah.
  final bool lewatTenggat;

  TukarJadwalItem({
    required this.id,
    required this.mode,
    required this.status,
    required this.alasan,
    required this.jadwalAsal,
    this.jadwalTujuan,
    this.tanggalBaru,
    this.catatanPenolakanRekan,
    this.catatanApproval,
    required this.diajukanAt,
    this.lewatTenggat = false,
  });

  factory TukarJadwalItem.fromJson(Map<String, dynamic> json) {
    return TukarJadwalItem(
      id: json['id'],
      mode: json['mode'] ?? 'tukar',
      status: json['status'] ?? '-',
      alasan: json['alasan'] ?? '-',
      jadwalAsal: JadwalRef.fromJson(json['jadwal_asal'] ?? {}),
      jadwalTujuan: json['jadwal_tujuan'] != null
          ? JadwalRef.fromJson(json['jadwal_tujuan'])
          : null,
      tanggalBaru: json['tanggal_baru'],
      catatanPenolakanRekan: json['catatan_penolakan_rekan'],
      catatanApproval: json['catatan_approval'],
      diajukanAt: json['diajukan_at'] ?? '-',
      lewatTenggat: json['lewat_tenggat'] ?? false,
    );
  }
}