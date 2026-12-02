class JadwalItem {
  final int jadwalId;
  final String tanggal; // format 'd M Y' dari backend, tampilkan apa adanya
  final String jenis;
  final String? shift;
  final bool bisaDiajukan;
  final int? karyawanId;
  final String? karyawanNama;

  /// Tanggal baris ini libur nasional, APA PUN jenis barisnya (backend
  /// 2 Des 2026). Dua keadaan diturunkan darinya:
  ///   liburNasionalSaya  = tanggalLiburNasional && jenis == 'libur'
  ///   masukDiTanggalMerah = tanggalLiburNasional && jenis != 'libur'
  final bool tanggalLiburNasional;

  final String? namaLibur;

  /// Libur saya jatuh karena libur nasional.
  bool get liburNasionalSaya => tanggalLiburNasional && jenis == 'libur';

  /// Saya masuk kerja di tanggal merah — biasanya berhubungan dengan
  /// kompensasi, dan sebelum 2 Des 2026 tidak terlihat di mana pun.
  bool get masukDiTanggalMerah => tanggalLiburNasional && jenis != 'libur';


  JadwalItem({
    required this.jadwalId,
    required this.tanggal,
    required this.jenis,
    this.shift,
    required this.bisaDiajukan,
    this.karyawanId,
    this.karyawanNama,
    this.tanggalLiburNasional = false,
    this.namaLibur,
  });

  factory JadwalItem.fromJson(Map<String, dynamic> json) {
    return JadwalItem(
      jadwalId: json['jadwal_id'],
      tanggal: json['tanggal'] ?? '-',
      jenis: json['jenis'] ?? '-',
      shift: json['shift'],
      bisaDiajukan: json['bisa_diajukan'] ?? true,
      karyawanId: json['karyawan_id'],
      karyawanNama: json['karyawan_nama'],
      tanggalLiburNasional: json['tanggal_libur_nasional'] ?? false,
      namaLibur: json['nama_libur'],
    );
  }
}