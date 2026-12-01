class JadwalItem {
  final int jadwalId;
  final String tanggal; // format 'd M Y' dari backend, tampilkan apa adanya
  final String jenis;
  final String? shift;
  final bool bisaDiajukan;
  final int? karyawanId;
  final String? karyawanNama;

  /// Baris libur yang jatuh karena libur nasional (backend fase 95/96).
  /// Beda dari libur mingguan: tukar/pindah ke sini BOLEH (keputusan RS),
  /// tapi karyawan harus tahu dia akan masuk kerja di hari itu.
  final bool liburNasional;

  /// Nama hari liburnya, mis. "HUT RI". Null kalau bukan libur nasional,
  /// atau kalau baris hari_liburs-nya sudah dihapus admin.
  final String? namaLibur;

  JadwalItem({
    required this.jadwalId,
    required this.tanggal,
    required this.jenis,
    this.shift,
    required this.bisaDiajukan,
    this.karyawanId,
    this.karyawanNama,
    this.liburNasional = false, 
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
      liburNasional: json['libur_nasional'] ?? false,
      namaLibur: json['nama_libur'],
    );
  }
}