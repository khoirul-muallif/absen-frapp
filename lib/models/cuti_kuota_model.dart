// lib/models/cuti_kuota_model.dart
class CutiKuotaItem {
  final int jenisCutiId;
  final String nama;
  final int? semester;
  final bool potongKuota;
  final bool perluLampiran;
  final int kuota;
  final int terpakai;
  final int sisa;

  /// Jenis ber-potong_kuota yang belum punya baris kuota: karyawan belum
  /// satu tahun masa kerja (backend fase 100). Beda dari sisa 0 karena
  /// habis — yang satu menunggu masa kerja, yang satu menunggu periode
  /// berikutnya, dan keduanya berbunyi `sisa: 0`.
  final bool belumBerhak;

  CutiKuotaItem({
    required this.jenisCutiId,
    required this.nama,
    this.semester,
    required this.potongKuota,
    required this.perluLampiran,
    required this.kuota,
    required this.terpakai,
    required this.sisa,
    this.belumBerhak = false,
  });

  factory CutiKuotaItem.fromJson(Map<String, dynamic> json) {
    return CutiKuotaItem(
      jenisCutiId: json['jenis_cuti_id'],
      nama: json['nama'] ?? '-',
      semester: json['semester'],
      potongKuota: json['potong_kuota'] ?? false,
      perluLampiran: json['perlu_lampiran'] ?? false,
      kuota: json['kuota'] ?? 0,
      terpakai: json['terpakai'] ?? 0,
      sisa: json['sisa'] ?? 0,
      belumBerhak: json['belum_berhak'] ?? false,
    );
  }
}