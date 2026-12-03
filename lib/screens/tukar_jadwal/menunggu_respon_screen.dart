// lib/screens/tukar_jadwal/menunggu_respon_screen.dart
import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../services/tukar_jadwal_service.dart';
import '../../models/tukar_jadwal_model.dart';
import '../../utils/snackbar_helper.dart';
import '../../widgets/dialog_konfirmasi.dart';
import '../../widgets/kartu_error.dart';

class MenungguResponScreen extends StatefulWidget {
  const MenungguResponScreen({super.key});

  @override
  State<MenungguResponScreen> createState() => _MenungguResponScreenState();
}

class _MenungguResponScreenState extends State<MenungguResponScreen> {
  final _service = TukarJadwalService();

  /// Dimiliki State, bukan dibuat per-dialog. Versi lama membuangnya di
  /// `finally` tepat setelah showDialog mengembalikan nilai — padahal
  /// animasi penutupan dialog masih berjalan dan TextField-nya masih
  /// memakai controller itu. Hasilnya layar merah sepersekian detik
  /// ("used after being disposed"), lalu hilang sendiri saat animasi
  /// selesai, jadi mudah dikira kedipan biasa.
  final _alasanTolakController = TextEditingController();

  List<TukarJadwalItem> _items = [];
  bool _loading = true;
  String? _error;

  /// Id pengajuan yang sedang diproses. Tanpa ini, tekan cepat dua kali
  /// mengirim dua request: yang pertama berhasil, yang kedua ditolak
  /// backend dengan "Pengajuan ini bukan lagi tahap menunggu respon
  /// rekan" — kotak merah besar yang terlihat seperti kegagalan padahal
  /// aksinya sudah berhasil.
  int? _sedangDiproses;
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _alasanTolakController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool tampilkanSpinner = true}) async {
    if (tampilkanSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final items = await _service.menungguResponSayaOrThrow();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      _tanganiGagal(e.message, tampilkanSpinner);
    } catch (_) {
      if (!mounted) return;
      _tanganiGagal('Terjadi kesalahan saat memuat data.', tampilkanSpinner);
    }
  }

  void _tanganiGagal(String pesan, bool tampilkanSpinner) {
    if (!tampilkanSpinner && _items.isNotEmpty) {
      showAppSnackBar(context, pesan, type: AppSnackBarType.error);
      return;
    }
    setState(() {
      _error = pesan;
      _loading = false;
    });
  }

  Future<void> _respon(TukarJadwalItem item, bool setuju) async {
    if (_sedangDiproses != null) return;

    String? catatan;
    if (!setuju) {
      catatan = await _tanyaAlasanTolak();
      if (catatan == null) return; // dialog dibatalkan
      if (!mounted) return;
    } else {
      // Tolak sudah punya dialog alasan; Setuju sebelumnya langsung
      // jalan — padahal ini yang menukar jadwal dua orang dan tidak
      // bisa ditarik kembali dari sini.
      final lanjut = await konfirmasi(
        context,
        judul: 'Setujui tukar jadwal?',
        pesan: 'Jadwal Anda tanggal '
            '${item.jadwalTujuan?.tanggal ?? '-'} akan ditukar dengan '
            '${item.jadwalAsal.karyawan}. Pengajuan diteruskan ke admin '
            'untuk disetujui.',
        labelAksi: 'Setujui',
        merusak: false,
      );
      if (!lanjut || !mounted) return;
    }

    setState(() => _sedangDiproses = item.id);

    try {
      final result = await _service.responRekan(item.id, setuju, catatan: catatan);
      if (!mounted) return;

      if (result['success'] == true) {
        showAppSnackBar(context, result['message'], type: AppSnackBarType.success);
        _loadData();
      } else {
        showAppSnackBar(context, result['message'] ?? 'Gagal merespon',
            type: AppSnackBarType.error);
      }
    } finally {
      if (mounted) setState(() => _sedangDiproses = null);
    }
  }

  Future<String?> _tanyaAlasanTolak() async {
    _alasanTolakController.clear();

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alasan menolak (opsional)'),
        content: TextField(
          controller: _alasanTolakController,
          maxLines: 2,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, _alasanTolakController.text.trim()),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Menunggu Respon Saya')),
      body: RefreshIndicator(
        onRefresh: () => _loadData(tampilkanSpinner: false),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 60, 16, 16),
                    children: [
                      KartuError(
                        pesan: _error!,
                        judul: 'Gagal memuat pengajuan',
                        onCobaLagi: _loadData,
                      ),
                    ],
                  )
                : _items.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 100),
                          Center(
                              child: Text(
                                  'Tidak ada pengajuan yang menunggu respon Anda')),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${item.jadwalAsal.karyawan} mengajukan tukar jadwal',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    // "(Libur)" bukan "-": shift null di
                                    // sini berarti barisnya hari libur,
                                    // dan backend memang mengizinkan
                                    // tukar dengan sisi libur (fase
                                    // 71-73). Strip tidak memberi tahu
                                    // apa pun; istilahnya disamakan
                                    // dengan TukarJadwalFormScreen.
                                    'Jadwal dia: ${item.jadwalAsal.tanggal} (${item.jadwalAsal.shift ?? 'Libur'})\n'
                                    'Jadwal Anda: ${item.jadwalTujuan?.tanggal ?? '-'} (${item.jadwalTujuan?.shift ?? 'Libur'})',
                                  ),
                                  const SizedBox(height: 4),
                                  Text('Alasan: ${item.alasan}'),
                                                                    Text('Alasan: ${item.alasan}'),

                                  // Backend menolak respon untuk pengajuan
                                  // yang lewat tenggat. Tanpa ini, rekan
                                  // menekan Setuju lalu baru tahu dari
                                  // pesan error.
                                  if (item.lewatTenggat)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Icon(Icons.schedule,
                                              size: 16,
                                              color: Theme.of(context).colorScheme.error),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Sudah lewat tenggat — tanggalnya sudah tiba atau lewat, '
                                              'jadi tidak bisa direspon lagi. Minta rekan Anda '
                                              'mengajukan ulang untuk tanggal lain.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Theme.of(context).colorScheme.error,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: (_sedangDiproses != null || item.lewatTenggat)
                                              ? null
                                              : () => _respon(item, true),
                                          child: const Text('Tolak'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: (_sedangDiproses != null || item.lewatTenggat)
                                              ? null
                                              : () => _respon(item, true),
                                          child: _sedangDiproses == item.id
                                              ? const SizedBox(
                                                  height: 18,
                                                  width: 18,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : const Text('Setuju'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}