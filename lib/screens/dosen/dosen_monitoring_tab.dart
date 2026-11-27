import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DosenMonitoringTab extends StatefulWidget {
  const DosenMonitoringTab({super.key});

  @override
  State<DosenMonitoringTab> createState() => _DosenMonitoringTabState();
}

class _DosenMonitoringTabState extends State<DosenMonitoringTab> {
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  String? _kodeSesiDipilih;

  void _tampilkanDialogPresensiManual({
    required String kodeSesi,
    required String mataKuliah,
    required int pertemuanKe,
    required String jenisPertemuan,
    required String modeKelas,
  }) {
    String? emailMahasiswaDipilih;
    String statusManual = 'Hadir'; // Pilihan: Hadir, Izin, Sakit
    final TextEditingController catatanController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.how_to_reg_rounded, color: Color(0xFF1E3A8A)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Input Presensi Manual',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$mataKuliah • Pertemuan $pertemuanKe ($modeKelas)',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pilih Mahasiswa',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 6),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('role', isEqualTo: 'mahasiswa')
                      .snapshots(),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(8.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    final mhsDocs = snap.data?.docs ?? [];
                    return DropdownButtonFormField<String>(
                      initialValue: emailMahasiswaDipilih,
                      isExpanded: true,
                      hint: const Text('Pilih nama / NIM mahasiswa'),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: mhsDocs.map((doc) {
                        final d = doc.data() as Map<String, dynamic>;
                        final String email = (d['email'] ?? '').toString();
                        final String nama = (d['nama'] ?? email).toString();
                        final String nim = (d['nim'] ?? '-').toString();
                        return DropdownMenuItem<String>(
                          value: email,
                          child: Text(
                            '$nama ($nim)',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setDialogState(() => emailMahasiswaDipilih = val),
                    );
                  },
                ),
                const SizedBox(height: 14),
                const Text(
                  'Status Kehadiran',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final opsi in ['Hadir', 'Izin', 'Sakit'])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            label: Center(
                              child: Text(
                                opsi,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: statusManual == opsi
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                              ),
                            ),
                            selectedColor: opsi == 'Hadir'
                                ? Colors.green
                                : opsi == 'Izin'
                                    ? Colors.orange
                                    : Colors.blue,
                            selected: statusManual == opsi,
                            onSelected: (_) =>
                                setDialogState(() => statusManual = opsi),
                          ),
                        ),
                      ),
                  ],
                ),
                if (statusManual != 'Hadir') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: catatanController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Keterangan $statusManual (Opsional)',
                      hintText: 'Contoh: Surat dokter diterima / Kegiatan kampus',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (emailMahasiswaDipilih == null ||
                    emailMahasiswaDipilih!.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pilih mahasiswa terlebih dahulu!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                // Cek duplikasi pada sesi yang sama
                final cekSudahAda = await FirebaseFirestore.instance
                    .collection('presensi')
                    .where('kode_sesi', isEqualTo: kodeSesi)
                    .where('email_mahasiswa', isEqualTo: emailMahasiswaDipilih)
                    .get();

                if (cekSudahAda.docs.isNotEmpty) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Mahasiswa tersebut sudah tercatat pada sesi ini!',
                        ),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                  return;
                }

                final String catatan = catatanController.text.trim();
                await FirebaseFirestore.instance.collection('presensi').add({
                  'kode_sesi': kodeSesi,
                  'mata_kuliah': mataKuliah,
                  'pertemuan_ke': pertemuanKe,
                  'jenis_pertemuan': jenisPertemuan,
                  'mode_kelas': modeKelas,
                  'email_mahasiswa': emailMahasiswaDipilih,
                  'device_id': 'manual_dosen',
                  'status': statusManual,
                  'metode': 'Manual Dosen ($statusManual)',
                  'latitude': 0.0,
                  'longitude': 0.0,
                  'jarak_meter': 0,
                  'keterangan_lokasi': catatan.isNotEmpty
                      ? 'Dicatat Dosen: $catatan'
                      : 'Input Manual oleh Dosen ($statusManual)',
                  'waktu_absen': FieldValue.serverTimestamp(),
                });

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Status "$statusManual" berhasil dicatat untuk mahasiswa!',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Simpan Presensi'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _hapusCatatanPresensi(String docId, String email) async {
    final bool? konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Data Presensi'),
        content: Text('Hapus catatan presensi milik $email pada sesi ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi == true) {
      await FirebaseFirestore.instance.collection('presensi').doc(docId).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Catatan presensi dihapus.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  String _formatWaktu(Timestamp? ts) {
    if (ts == null) return 'Baru saja';
    final DateTime dt = ts.toDate().toLocal();
    final String jam = dt.hour.toString().padLeft(2, '0');
    final String menit = dt.minute.toString().padLeft(2, '0');
    return '$jam:$menit WITA';
  }

  @override
  Widget build(BuildContext context) {
    final String emailDosen = _currentUser?.email ?? '';

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('sesi_aktif')
          .where('status', isEqualTo: 'aktif')
          .snapshots(),
      builder: (context, sesiSnap) {
        if (sesiSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final allSesiDocs = sesiSnap.data?.docs ?? [];
        // Filter sesi milik dosen yang sedang login (atau tampilkan semua jika email_dosen kosong)
        final sesiDocs = allSesiDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final String pemilik = (data['email_dosen'] ?? '').toString();
          return pemilik.isEmpty || pemilik == emailDosen;
        }).toList();

        if (sesiDocs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.sensors_off_rounded,
                      size: 56, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  const Text(
                    'Tidak Ada Sesi Perkuliahan Aktif',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Buka sesi presensi terlebih dahulu pada tab Sesi Kelas untuk memantau kehadiran dan mengisi absen manual.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }

        // Pastikan kode sesi yang dipilih valid
        final List<String> daftarKode = sesiDocs.map((doc) {
          final d = doc.data() as Map<String, dynamic>;
          return (d['kode_sesi'] ?? doc.id).toString();
        }).toList();

        if (_kodeSesiDipilih == null || !daftarKode.contains(_kodeSesiDipilih)) {
          _kodeSesiDipilih = daftarKode.first;
        }

        final selectedDoc = sesiDocs.firstWhere((doc) {
          final d = doc.data() as Map<String, dynamic>;
          return (d['kode_sesi'] ?? doc.id).toString() == _kodeSesiDipilih;
        });
        final selectedData = selectedDoc.data() as Map<String, dynamic>;

        final String kodeSesiAktif = _kodeSesiDipilih!;
        final String mataKuliah =
            (selectedData['mata_kuliah'] ?? 'Mata Kuliah').toString();
        final int pertemuanKe = selectedData['pertemuan_ke'] ?? 1;
        final String jenisPertemuan =
            (selectedData['jenis_pertemuan'] ?? 'Perkuliahan').toString();
        final String modeKelas =
            (selectedData['mode_kelas'] ?? 'Luring').toString();
        final String tokenKelas =
            (selectedData['token_kelas'] ?? '-').toString();

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .where('role', isEqualTo: 'mahasiswa')
              .snapshots(),
          builder: (context, usersSnap) {
            final Map<String, Map<String, String>> mapMahasiswa = {};
            for (var u in usersSnap.data?.docs ?? []) {
              final ud = u.data() as Map<String, dynamic>;
              final String email = (ud['email'] ?? '').toString();
              if (email.isNotEmpty) {
                mapMahasiswa[email] = {
                  'nama': (ud['nama'] ?? email).toString(),
                  'nim': (ud['nim'] ?? '-').toString(),
                };
              }
            }

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('presensi')
                  .where('kode_sesi', isEqualTo: kodeSesiAktif)
                  .snapshots(),
              builder: (context, presensiSnap) {
                final presensiDocs = presensiSnap.data?.docs ?? [];

                int countHadir = 0;
                int countIzin = 0;
                int countSakit = 0;

                for (var doc in presensiDocs) {
                  final d = doc.data() as Map<String, dynamic>;
                  final String st = (d['status'] ?? 'Hadir').toString();
                  if (st == 'Hadir') {
                    countHadir++;
                  } else if (st == 'Izin') {
                    countIzin++;
                  } else if (st == 'Sakit') {
                    countSakit++;
                  }
                }

                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Pemilih Sesi Aktif
                      DropdownButtonFormField<String>(
                        initialValue: kodeSesiAktif,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Sesi Aktif Dipantau',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: sesiDocs.map((doc) {
                          final d = doc.data() as Map<String, dynamic>;
                          final String kode =
                              (d['kode_sesi'] ?? doc.id).toString();
                          final String mk =
                              (d['mata_kuliah'] ?? 'Mata Kuliah').toString();
                          final int pert = d['pertemuan_ke'] ?? 1;
                          return DropdownMenuItem<String>(
                            value: kode,
                            child: Text(
                              '$mk • Pertemuan $pert ($modeKelas)',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _kodeSesiDipilih = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      // Kartu Info Token & Tombol Isi Absen/Izin/Sakit Manual
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'TOKEN KELAS AKTIF',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    tokenKelas,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _tampilkanDialogPresensiManual(
                                kodeSesi: kodeSesiAktif,
                                mataKuliah: mataKuliah,
                                pertemuanKe: pertemuanKe,
                                jenisPertemuan: jenisPertemuan,
                                modeKelas: modeKelas,
                              ),
                              icon: const Icon(Icons.edit_note_rounded, size: 18),
                              label: const Text(
                                'Input Manual',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF1E3A8A),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Ringkasan Hadir / Izin / Sakit
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatBox('Hadir', '$countHadir', Colors.green),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildStatBox('Izin', '$countIzin', Colors.orange),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildStatBox('Sakit', '$countSakit', Colors.blue),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Text(
                        'Daftar Kehadiran Mahasiswa (${presensiDocs.length})',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Daftar Log Presensi Real-Time
                      Expanded(
                        child: presensiDocs.isEmpty
                            ? const Center(
                                child: Text(
                                  'Belum ada mahasiswa yang melakukan presensi pada sesi ini.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey, fontSize: 13),
                                ),
                              )
                            : ListView.builder(
                                itemCount: presensiDocs.length,
                                itemBuilder: (context, index) {
                                  final doc = presensiDocs[index];
                                  final d = doc.data() as Map<String, dynamic>;
                                  final String email =
                                      (d['email_mahasiswa'] ?? '-').toString();
                                  final String status =
                                      (d['status'] ?? 'Hadir').toString();
                                  final String metode =
                                      (d['metode'] ?? '-').toString();
                                  final String ketLokasi =
                                      (d['keterangan_lokasi'] ?? '').toString();
                                  final Timestamp? waktu =
                                      d['waktu_absen'] as Timestamp?;

                                  final String namaMhs =
                                      mapMahasiswa[email]?['nama'] ?? email;
                                  final String nimMhs =
                                      mapMahasiswa[email]?['nim'] ?? '-';

                                  final Color statusColor = status == 'Hadir'
                                      ? Colors.green
                                      : status == 'Izin'
                                          ? Colors.orange
                                          : Colors.blue;

                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor:
                                            statusColor.withValues(alpha: 0.15),
                                        child: Text(
                                          status[0],
                                          style: TextStyle(
                                            color: statusColor,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        namaMhs,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      subtitle: Text(
                                        'NIM: $nimMhs • ${_formatWaktu(waktu)}\n'
                                        '$metode${ketLokasi.isNotEmpty ? ' • $ketLokasi' : ''}',
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                      isThreeLine: true,
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(
                                                  alpha: 0.15),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              status,
                                              style: TextStyle(
                                                color: statusColor,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              size: 19,
                                              color: Colors.red,
                                            ),
                                            onPressed: () =>
                                                _hapusCatatanPresensi(
                                                    doc.id, email),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildStatBox(String label, String nilai, Color warna) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warna.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            nilai,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: warna,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}