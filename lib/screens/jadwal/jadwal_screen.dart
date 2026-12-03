import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../models/jadwal_model.dart';
import '../../services/api_client.dart';
import '../../services/jadwal_service.dart';
import '../tukar_jadwal/tukar_jadwal_form_screen.dart';
import '../../widgets/kartu_error.dart';

(String, Color) _jenisDisplay(String jenis) {
  switch (jenis) {
    case 'reguler':
      return ('Kerja', const Color(0xFF1D9E75));
    case 'piket':
      return ('Piket', const Color(0xFF0D6E4F));
    case 'libur':
      return ('Libur', const Color(0xFF9E9E9E));
    case 'cuti':
      return ('Cuti', const Color(0xFFF57C00));
    case 'dinas':
      return ('Dinas', const Color(0xFF7B1FA2));

    default:
      return (jenis, const Color(0xFF9E9E9E));
  }
}

// Backend mengirim tanggal 'd M Y' (contoh "15 Oct 2026", nama bulan
// Inggris). Dikunci locale en_US di sini -- jangan bergantung locale
// default device, yang sekarang id_ID (lihat main.dart).
DateTime? _parseTanggal(String tanggal) {
  try {
    return DateFormat('d MMM yyyy', 'en_US').parse(tanggal);
  } catch (_) {
    return null;
  }
}

class JadwalScreen extends StatefulWidget {
  const JadwalScreen({super.key});

  @override
  State<JadwalScreen> createState() => _JadwalScreenState();
}

class _JadwalScreenState extends State<JadwalScreen> {
  final _service = JadwalService();

  DateTime _focusedMonth = DateTime.now();
  DateTime? _selectedDay;
  bool _loading = true;
  String? _pesanGagal;
  Map<DateTime, JadwalItem> _jadwalPerHari = {};

  /// Penanda request terakhir yang diminta. Satu swipe di kalender sudah
  /// satu halaman, jadi berpindah bulan beruntun gampang sekali — dan
  /// urutan mendaratnya tidak dijamin. Tanpa ini, hasil bulan lama bisa
  /// menimpa bulan yang sedang tampil, dan salahnya tidak kelihatan
  /// sebagai error: titik warna di tanggal sekadar jadi keliru.
  int _requestTerakhir = 0;

  @override
  void initState() {
    super.initState();
    _selectedDay = _key(DateTime.now());
    _loadBulan(_focusedMonth);
  }

  DateTime _key(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _loadBulan(DateTime bulan) async {
    final idRequest = ++_requestTerakhir;

    setState(() {
      // _focusedMonth ikut di-set di sini supaya header kalender dan data
      // yang sedang dimuat tidak pernah terpisah. Sebelumnya di-assign
      // tanpa setState di onPageChanged, dan cuma kebetulan tidak terlihat
      // rusak karena setState di bawah menyusul.
      _focusedMonth = bulan;
      _loading = true;
      _pesanGagal = null;
    });

    final awal = DateTime(bulan.year, bulan.month, 1);
    final akhir = DateTime(bulan.year, bulan.month + 1, 0);
    final format = DateFormat('yyyy-MM-dd');

    try {
      // .timeout() di sini dibuang — sejak 3d89e53 batas waktu dipasang di
      // ApiClient dan berlaku ke semua request.
      final items = await _service.sayaDalamRentangOrThrow(
        format.format(awal),
        format.format(akhir),
      );

      if (!mounted || idRequest != _requestTerakhir) return;

      final perHari = <DateTime, JadwalItem>{};
      for (final item in items) {
        final tgl = _parseTanggal(item.tanggal);
        if (tgl != null) perHari[_key(tgl)] = item;
      }

      setState(() {
        _jadwalPerHari = perHari;
        _loading = false;
      });
    } on ApiException catch (e) {
      // Sejak 3d89e53, kegagalan level socket juga sampai ke sini sebagai
      // ApiException, jadi pesannya bisa dipakai apa adanya — tidak lagi
      // perlu teks generik yang tidak memberi tahu apa-apa.
      if (!mounted || idRequest != _requestTerakhir) return;
      _tanganiGagal(e.message);
    } catch (_) {
      if (!mounted || idRequest != _requestTerakhir) return;
      _tanganiGagal('Terjadi kesalahan saat memuat jadwal.');
    }
  }

  void _tanganiGagal(String pesan) {
    setState(() {
      _jadwalPerHari = {};
      _loading = false;
      _pesanGagal = pesan;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedDay != null ? _jadwalPerHari[_selectedDay] : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal')),
      body: RefreshIndicator(
        onRefresh: () => _loadBulan(_focusedMonth),
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            if (_loading) const LinearProgressIndicator(),
            const SizedBox(height: 4),
            // Kartu gagal di ATAS kalender. Sebelumnya di bawah legenda,
            // jadi saat gagal yang terlihat adalah kalender kosong tanpa
            // titik warna — terbaca sebagai "memang tidak ada jadwal",
            // dan pesan gagalnya baru ketahuan setelah digulir.
            if (_pesanGagal != null) ...[
              KartuError(
                pesan: _pesanGagal!,
                judul: 'Gagal memuat jadwal bulan ini',
                onCobaLagi: () => _loadBulan(_focusedMonth),
              ),
              const SizedBox(height: 12),
            ],
            TableCalendar<JadwalItem>(
              locale: 'id_ID',
              firstDay: DateTime(2025, 1, 1),
              lastDay: DateTime(2030, 12, 31),
              focusedDay: _focusedMonth,
              calendarFormat: CalendarFormat.month,
              headerStyle: const HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
              ),
              selectedDayPredicate: (day) =>
                  _selectedDay != null && isSameDay(_selectedDay, day),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = _key(selectedDay);
                  _focusedMonth = focusedDay;
                });
              },
              onPageChanged: _loadBulan,
              calendarBuilders: CalendarBuilders(
                defaultBuilder: (context, day, _) => _buildDayCell(context, day),
                todayBuilder: (context, day, _) =>
                    _buildDayCell(context, day, isToday: true),
                selectedBuilder: (context, day, _) =>
                    _buildDayCell(context, day, isSelected: true),
                outsideBuilder: (context, day, _) =>
                    _buildDayCell(context, day, isOutside: true),
              ),
            ),
            const SizedBox(height: 16),
            const _Legenda(),
            const SizedBox(height: 16),
            if (selected != null)
              _DetailCard(
                tanggal: _selectedDay!,
                item: selected,
                // Jenis ikut dicek, bukan cuma tanggal. Cuti dan dinas sudah
                // approved — menukarnya tidak masuk akal, dan backend akan
                // menolak. Libur juga: mode tukar butuh jadwal kerja, mode
                // pindah butuh asal hari kerja (fase 66). Sebelumnya tombol
                // tetap muncul lalu ditolak setelah ditekan; temuan 6 Nov.
                bisaDiajukan: _selectedDay!.isAfter(_key(DateTime.now())) &&
                    (selected.jenis == 'reguler' || selected.jenis == 'piket'),
                onAjukan: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          TukarJadwalFormScreen(tanggalAwal: _selectedDay),
                    ),
                  );
                  _loadBulan(_focusedMonth);
                },
              )
            // Tanggal ditekan tapi tidak ada jadwalnya: sebelumnya TIDAK
            // ada apa pun yang muncul — tidak ada kartu, tidak ada pesan.
            // Diam total saat ditekan adalah umpan balik terburuk; karyawan
            // tidak tahu apakah memang kosong atau ketukannya tidak
            // terdaftar.
            else if (_selectedDay != null && !_loading && _pesanGagal == null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(Icons.event_busy_outlined,
                          size: 32, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      Text(
                        'Tidak ada jadwal di tanggal ini',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Hari libur mingguan karyawan umum memang tidak '
                        'punya baris jadwal. Kalau menurut Anda seharusnya '
                        'ada, hubungi admin.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayCell(
    BuildContext context,
    DateTime day, {
    bool isToday = false,
    bool isSelected = false,
    bool isOutside = false,
  }) {
    final item = _jadwalPerHari[_key(day)];
    final warna = item != null ? _jenisDisplay(item.jenis).$2 : null;

    return Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected
            ? Theme.of(context).colorScheme.primary
            : warna?.withValues(alpha: 0.18),
        border: isToday && !isSelected
            ? Border.all(color: Theme.of(context).colorScheme.primary, width: 1.5)
            : null,
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${day.day}',
            style: TextStyle(
              color: isSelected ? Colors.white : (isOutside ? Colors.grey[400] : null),
              fontWeight: isToday ? FontWeight.bold : null,
            ),
          ),
          if (item != null)
            Container(
              width: item.tanggalLiburNasional ? 10 : 5,
              height: item.tanggalLiburNasional ? 10 : 5,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? Colors.white : warna,
                // Libur nasional dibedakan lewat cincin, bukan warna
                // keenam: warna dipetakan dari `jenis` dan legenda
                // mengikuti daftar yang sama, jadi menambah warna di sini
                // berarti _jenisDisplay() harus menerima sesuatu yang
                // bukan jenis. Cincin bekerja untuk SEMUA jenis — nanti
                // juga berlaku kalau piket di tanggal merah ikut ditandai.
                border: item.tanggalLiburNasional
                    ? Border.all(
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFFF57C00),
                        width: 1.2,
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda();

  @override
  Widget build(BuildContext context) {
    // 'piket' dulu tidak ada di legenda dan warnanya sama persis dengan
    // reguler, jadi label "Piket (Kerja)" di kartu detail tidak bisa
    // dicocokkan dengan apa pun di bawah kalender. Sekarang punya warna
    // sendiri — piket juga jadi bisa dibedakan dari hari kerja biasa
    // di kalender, informasi yang sebelumnya hilang.
    const jenisList = ['reguler', 'piket', 'libur', 'cuti', 'dinas'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: jenisList.map((jenis) {
            final (label, warna) = _jenisDisplay(jenis);
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: warna),
                ),
                const SizedBox(width: 4),
                Text(label, style: const TextStyle(fontSize: 12)),
              ],
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF9E9E9E),
                border: Border.all(color: const Color(0xFFF57C00), width: 1.5),
              ),
            ),
            const SizedBox(width: 4),
            const Text('Bercincin = tanggal libur nasional',
                style: TextStyle(fontSize: 12)),
          ],
        ),
      ],
    );
  }
}

class _DetailCard extends StatelessWidget {
  final DateTime tanggal;
  final JadwalItem item;
  final bool bisaDiajukan;
  final VoidCallback onAjukan;
  const _DetailCard({
    required this.tanggal,
    required this.item,
    required this.bisaDiajukan,
    required this.onAjukan,
  });
  /// Dua sebab berbeda, dan menyebut yang salah membingungkan: piket
  /// SEBENARNYA bisa ditukar — yang tidak bisa tanggalnya (tenggat H-1,
  /// 3 Des 2026).
  String _alasanTidakBisaDiajukan() {
    final hariIni = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

    if (!tanggal.isAfter(hariIni)) {
      return 'Pengajuan tukar/pindah paling lambat sehari sebelum tanggalnya.';
    }

    final (label, _) = _jenisDisplay(item.jenis);

    return item.jenis == 'libur'
        ? 'Hari libur tidak bisa ditukar. Pilih hari kerja Anda.'
        : 'Jadwal $label tidak bisa ditukar atau dipindah.';
  }

  @override
  Widget build(BuildContext context) {
    final (label, warna) = _jenisDisplay(item.jenis);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: warna),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.tanggal, style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(label, style: TextStyle(color: warna, fontWeight: FontWeight.w600)),
                      if (item.masukDiTanggalMerah)
                        Text(
                          item.namaLibur != null
                              ? 'Masuk di hari libur nasional (${item.namaLibur})'
                              : 'Masuk di hari libur nasional',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      else if (item.liburNasionalSaya)
                        Text(
                          item.namaLibur != null
                              ? 'Libur nasional: ${item.namaLibur}'
                              : 'Libur nasional',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (item.shift != null) Text('Shift: ${item.shift}'),
                    ],
                  ),
                ),
              ],
            ),
            if (bisaDiajukan) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onAjukan,
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: const Text('Ajukan Tukar/Pindah'),
                ),
              ),
            ] else if (!tanggal.isBefore(DateTime(
                DateTime.now().year, DateTime.now().month, DateTime.now().day))) ...[
              const SizedBox(height: 12),
              Text(
                _alasanTidakBisaDiajukan(),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }
}