import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/user_service.dart';

class MhsJadwalTab extends StatelessWidget {
  const MhsJadwalTab({super.key});

  String _namaHariIni() {
    const hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    return hari[DateTime.now().weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final String emailUser = FirebaseAuth.instance.currentUser?.email?.toLowerCase() ?? '';
    final String hariIni = _namaHariIni();

    return StreamBuilder<DocumentSnapshot>(
      stream: UserService.streamProfilUser(),
      builder: (context, userSnap) {
        final uData = userSnap.data?.data() as Map<String, dynamic>?;
        final String semesterMhs = uData?['semester'] ?? '5';

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('mata_kuliah')
              .where('semester', isEqualTo: semesterMhs)
              .snapshots(),
          builder: (context, mkSnap) {
            if (mkSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final mkDocs = mkSnap.data?.docs ?? [];

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('presensi')
                  .where('email_mahasiswa', isEqualTo: emailUser)
                  .snapshots(),
              builder: (context, presensiSnap) {
                final presensiDocs = presensiSnap.data?.docs ?? [];

                // Hitung kehadiran per mata kuliah
                final Map<String, int> jumlahHadirPerMk = {};
                for (var doc in presensiDocs) {
                  final d = doc.data() as Map<String, dynamic>;
                  final String mk = d['mata_kuliah'] ?? '';
                  jumlahHadirPerMk[mk] = (jumlahHadirPerMk[mk] ?? 0) + 1;
                }

                // Cek jadwal kuliah hari ini sebagai pengingat otomatis
                final jadwalHariIni = mkDocs.where((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  return (d['hari'] ?? '').toString().toLowerCase() == hariIni.toLowerCase();
                }).toList();

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Banner Pengingat Jadwal Kuliah Hari Ini
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)]),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.notifications_active_rounded, color: Colors.amberAccent, size: 28),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pengingat Jadwal • Hari $hariIni',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    jadwalHariIni.isEmpty
                                        ? 'Tidak ada jadwal perkuliahan hari ini.'
                                        : 'Ada ${jadwalHariIni.length} mata kuliah hari ini. Siapkan sidik jari & GPS!',
                                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 2. Grafik Batang Statistik Kehadiran per Mata Kuliah
                      const Text(
                        'Grafik Kehadiran Mata Kuliah (Target ≥ 75%)',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      if (mkDocs.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(
                              child: Text('Belum ada mata kuliah untuk Semester ini.', style: TextStyle(color: Colors.grey)),
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            children: mkDocs.map((doc) {
                              final d = doc.data() as Map<String, dynamic>;
                              final String namaMk = d['nama_matkul'] ?? '-';
                              final int totalPertemuan = d['total_pertemuan'] ?? 16;
                              final int hadir = jumlahHadirPerMk[namaMk] ?? 0;
                              final double rasio = (hadir / totalPertemuan).clamp(0.0, 1.0);
                              final int persen = (rasio * 100).round();
                              final Color barColor = persen >= 75
                                  ? Colors.green
                                  : persen >= 50
                                      ? Colors.orange
                                      : const Color(0xFF2563EB);

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            namaMk,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Text(
                                          '$hadir/$totalPertemuan ($persen%)',
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: barColor),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: rasio,
                                        minHeight: 10,
                                        backgroundColor: Colors.grey.shade200,
                                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                      const SizedBox(height: 20),

                      // 3. Daftar Lengkap Jadwal Kuliah Semester Ini
                      Text(
                        'Daftar Mata Kuliah Semester $semesterMhs',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      ...mkDocs.map((doc) {
                        final d = doc.data() as Map<String, dynamic>;
                        final bool isHariIni = (d['hari'] ?? '').toString().toLowerCase() == hariIni.toLowerCase();

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isHariIni ? Colors.amber.shade700 : const Color(0xFF1E3A8A),
                              child: Text('${d['sks'] ?? 3}SKS', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                            title: Text(d['nama_matkul'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            subtitle: Text(
                              '${d['nama_dosen']}\n${d['hari']}, ${d['jam']} • ${d['ruangan']}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            isThreeLine: true,
                          ),
                        );
                      }),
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
}