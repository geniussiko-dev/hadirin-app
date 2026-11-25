import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DosenMonitoringTab extends StatelessWidget {
  const DosenMonitoringTab({super.key});

  Future<void> _resetDeviceBinding(BuildContext context, String docId, String emailMhs) async {
    await FirebaseFirestore.instance.collection('presensi').doc(docId).update({
      'device_id': 'UNLOCKED_BY_DOSEN_${DateTime.now().millisecondsSinceEpoch}',
    });

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kunci perangkat milik $emailMhs dilepas. HP tersebut kini dapat dipakai mahasiswa lain.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // Fitur Absen Manual (Darurat) oleh Dosen untuk HP tanpa sensor sidik jari / kendala teknis
  void _tampilkanDialogAbsenManual(
    BuildContext context, {
    required String kodeSesi,
    required String namaMk,
    required String semesterMk,
    required int pertemuanKe,
    required String jenisPertemuan,
  }) {
    String? emailDipilih;
    final TextEditingController alasanController = TextEditingController(
      text: 'HP tidak memiliki sensor sidik jari',
    );
    bool sedangMenyimpan = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          title: const Row(
            children: [
              Icon(Icons.how_to_reg_rounded, color: Color(0xFF1E3A8A)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Absen Manual (Darurat)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: MediaQuery.of(context).size.width,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.shade200),
                    ),
                    child: Text(
                      'Gunakan fitur ini hanya untuk mahasiswa yang hadir fisik di kelas namun HP-nya tidak mendukung sidik jari atau mengalami kendala teknis.',
                      style: TextStyle(fontSize: 11, color: Colors.amber.shade900),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Pilih Mahasiswa',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .where('role', isEqualTo: 'Mahasiswa')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: LinearProgressIndicator());
                      }

                      final semuaMhs = snapshot.data?.docs ?? [];
                      // Prioritaskan mahasiswa di semester yang sama jika tersedia
                      final mhsSemesterCocok = semesterMk.isNotEmpty
                          ? semuaMhs.where((d) => (d.data() as Map<String, dynamic>)['semester'] == semesterMk).toList()
                          : semuaMhs;
                      final daftarMhs = mhsSemesterCocok.isNotEmpty ? mhsSemesterCocok : semuaMhs;

                      if (daftarMhs.isEmpty) {
                        return const Text(
                          'Belum ada akun Mahasiswa yang terdaftar di sistem.',
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        );
                      }

                      return DropdownButtonFormField<String>(
                        value: emailDipilih,
                        isExpanded: true,
                        hint: const Text('Pilih Nama / NIM Mahasiswa', style: TextStyle(fontSize: 13)),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: daftarMhs.map((doc) {
                          final d = doc.data() as Map<String, dynamic>;
                          final nama = d['nama'] ?? doc.id;
                          final nim = d['nim'] ?? '-';
                          return DropdownMenuItem<String>(
                            value: doc.id,
                            child: Text(
                              '$nama ($nim)',
                              style: const TextStyle(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) => setDialogState(() => emailDipilih = val),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: alasanController,
                    decoration: const InputDecoration(
                      labelText: 'Keterangan / Alasan Pengecualian',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: sedangMenyimpan ? null : () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
              ),
              onPressed: sedangMenyimpan
                  ? null
                  : () async {
                      if (emailDipilih == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Pilih mahasiswa terlebih dahulu!'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => sedangMenyimpan = true);

                      // Cek agar mahasiswa tidak terabsen ganda pada sesi yang sama
                      final cekDuplikat = await FirebaseFirestore.instance
                          .collection('presensi')
                          .where('kode_sesi', isEqualTo: kodeSesi)
                          .where('email_mahasiswa', isEqualTo: emailDipilih)
                          .get();

                      if (cekDuplikat.docs.isNotEmpty) {
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('$emailDipilih sudah tercatat hadir pada sesi ini!'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        }
                        return;
                      }

                      final String alasan = alasanController.text.trim().isEmpty
                          ? 'Verifikasi fisik di kelas oleh Dosen'
                          : alasanController.text.trim();

                      await FirebaseFirestore.instance.collection('presensi').add({
                        'kode_sesi': kodeSesi,
                        'mata_kuliah': namaMk,
                        'pertemuan_ke': pertemuanKe,
                        'jenis_pertemuan': jenisPertemuan,
                        'email_mahasiswa': emailDipilih,
                        'device_id': 'MANUAL_BY_DOSEN_${DateTime.now().millisecondsSinceEpoch}',
                        'waktu_absen': FieldValue.serverTimestamp(),
                        'metode': 'Manual Dosen (Darurat)',
                        'status': 'Hadir',
                        'latitude': 0.0,
                        'longitude': 0.0,
                        'jarak_meter': 0,
                        'keterangan_lokasi': alasan,
                      });

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Kehadiran $emailDipilih berhasil dicatat secara manual!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: Text(sedangMenyimpan ? 'Menyimpan...' : 'Catat Hadir'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String emailDosen = FirebaseAuth.instance.currentUser?.email?.toLowerCase() ?? '';

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('sesi_aktif')
          .where('email_dosen', isEqualTo: emailDosen)
          .where('status', isEqualTo: 'aktif')
          .snapshots(),
      builder: (context, sesiSnap) {
        if (sesiSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final sesiDocs = sesiSnap.data?.docs ?? [];
        if (sesiDocs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.sensors_off, size: 60, color: Colors.grey),
                SizedBox(height: 12),
                Text(
                  'Tidak ada sesi kelas aktif saat ini.',
                  style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4),
                Text(
                  'Buka sesi di tab Sesi untuk memantau kehadiran real-time.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        final activeSesi = sesiDocs.first.data() as Map<String, dynamic>;
        final String kodeSesi = activeSesi['kode_sesi'] ?? sesiDocs.first.id;
        final String namaMk = activeSesi['mata_kuliah'] ?? '-';
        final String semesterMk = (activeSesi['semester'] ?? '').toString();
        final int pertemuanKe = activeSesi['pertemuan_ke'] ?? 1;
        final String jenisPertemuan = activeSesi['jenis_pertemuan'] ?? 'Perkuliahan';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Sesi Aktif + Tombol Absen Manual (Darurat)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: const Color(0xFF1E3A8A).withOpacity(0.08),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              namaMk,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Color(0xFF1E3A8A),
                              ),
                            ),
                            Text(
                              'Pertemuan ke-$pertemuanKe ($jenisPertemuan)',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const Chip(
                        label: Text(
                          'LIVE',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                        backgroundColor: Colors.green,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1E3A8A),
                        side: const BorderSide(color: Color(0xFF1E3A8A)),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => _tampilkanDialogAbsenManual(
                        context,
                        kodeSesi: kodeSesi,
                        namaMk: namaMk,
                        semesterMk: semesterMk,
                        pertemuanKe: pertemuanKe,
                        jenisPertemuan: jenisPertemuan,
                      ),
                      icon: const Icon(Icons.how_to_reg_rounded, size: 18),
                      label: const Text(
                        'Absen Manual (HP Tanpa Sidik Jari / Darurat)',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Daftar Mahasiswa yang Sudah Tercatat Hadir
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('presensi')
                    .where('kode_sesi', isEqualTo: kodeSesi)
                    .snapshots(),
                builder: (context, presensiSnap) {
                  final listHadir = presensiSnap.data?.docs ?? [];
                  if (listHadir.isEmpty) {
                    return const Center(
                      child: Text(
                        'Menunggu mahasiswa melakukan presensi...',
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: listHadir.length,
                    itemBuilder: (context, index) {
                      final doc = listHadir[index];
                      final d = doc.data() as Map<String, dynamic>;
                      final String emailMhs = d['email_mahasiswa'] ?? '-';
                      final String deviceId = d['device_id'] ?? '-';
                      final String metode = d['metode'] ?? 'Sidik Jari + GPS';
                      final bool isUnlocked = deviceId.startsWith('UNLOCKED_BY_DOSEN');
                      final bool isManual = deviceId.startsWith('MANUAL_BY_DOSEN');

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isManual ? Colors.indigo : Colors.green,
                            child: Icon(
                              isManual ? Icons.how_to_reg : Icons.check,
                              color: Colors.white,
                            ),
                          ),
                          title: Text(
                            emailMhs,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          subtitle: Text(
                            '${d['keterangan_lokasi'] ?? 'Terverifikasi'} ($metode)\n'
                            'ID HP: ${isManual ? 'Input Manual Dosen' : isUnlocked ? 'Dilepas Darurat' : deviceId}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          isThreeLine: true,
                          trailing: (isUnlocked || isManual)
                              ? const Icon(Icons.verified_outlined, color: Colors.indigo)
                              : IconButton(
                                  tooltip: 'Lepas Kunci Perangkat (Darurat)',
                                  icon: const Icon(Icons.phonelink_erase_rounded, color: Colors.red),
                                  onPressed: () => _resetDeviceBinding(context, doc.id, emailMhs),
                                ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}