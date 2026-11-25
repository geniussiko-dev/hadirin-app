import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DosenRiwayatTab extends StatefulWidget {
  const DosenRiwayatTab({super.key});

  @override
  State<DosenRiwayatTab> createState() => _DosenRiwayatTabState();
}

class _DosenRiwayatTabState extends State<DosenRiwayatTab> {
  String? _matkulDipilih;
  int _pertemuanFilter = 0; // 0 = Semua Pertemuan, 1..16 = Pertemuan spesifik

  Future<void> _eksporCsvMandiri(String namaMatkul, List<QueryDocumentSnapshot> docs) async {
    final buffer = StringBuffer();
    buffer.writeln('No,Email Mahasiswa,Mata Kuliah,Pertemuan,Status,Metode');

    for (int i = 0; i < docs.length; i++) {
      final d = docs[i].data() as Map<String, dynamic>;
      buffer.writeln(
        '${i + 1},${d['email_mahasiswa'] ?? '-'},$namaMatkul,${d['pertemuan_ke'] ?? 1},${d['status'] ?? 'Hadir'},${d['metode'] ?? '-'}',
      );
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Laporan CSV berhasil disalin ke Clipboard! Siap ditempel di Excel / WhatsApp.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String emailDosen = FirebaseAuth.instance.currentUser?.email?.toLowerCase() ?? '';

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('mata_kuliah')
          .where('email_dosen', isEqualTo: emailDosen)
          .snapshots(),
      builder: (context, mkSnap) {
        final mkDocs = mkSnap.data?.docs ?? [];
        if (mkDocs.isEmpty) {
          return const Center(
            child: Text('Belum ada mata kuliah ampuan untuk direkap.', style: TextStyle(color: Colors.grey)),
          );
        }

        final daftarNamaMk = mkDocs
            .map((d) => (d.data() as Map<String, dynamic>)['nama_matkul'].toString())
            .toList();

        if (_matkulDipilih == null || !daftarNamaMk.contains(_matkulDipilih)) {
          _matkulDipilih = daftarNamaMk.first;
        }

        return Column(
          children: [
            // Panel Filter Mata Kuliah & Pertemuan (1 - 16)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: _matkulDipilih,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Mata Kuliah Rekapitulasi',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: daftarNamaMk
                        .map((mk) => DropdownMenuItem(value: mk, child: Text(mk, style: const TextStyle(fontSize: 13))))
                        .toList(),
                    onChanged: (val) => setState(() => _matkulDipilih = val),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: _pertemuanFilter,
                    decoration: const InputDecoration(
                      labelText: 'Filter Pertemuan',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: [
                      const DropdownMenuItem<int>(
                        value: 0,
                        child: Text('Semua Pertemuan (Rekap Total 16 Pertemuan)', style: TextStyle(fontSize: 13)),
                      ),
                      ...List.generate(16, (i) {
                        final ke = i + 1;
                        final label = ke == 8
                            ? 'Pertemuan 8 (UTS)'
                            : ke == 16
                                ? 'Pertemuan 16 (UAS)'
                                : 'Pertemuan $ke';
                        return DropdownMenuItem<int>(
                          value: ke,
                          child: Text(label, style: const TextStyle(fontSize: 13)),
                        );
                      }),
                    ],
                    onChanged: (val) => setState(() => _pertemuanFilter = val!),
                  ),
                ],
              ),
            ),

            // Rekap Kehadiran sesuai Mata Kuliah & Pertemuan yang dipilih
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('presensi')
                    .where('mata_kuliah', isEqualTo: _matkulDipilih)
                    .snapshots(),
                builder: (context, presensiSnap) {
                  if (presensiSnap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final allDocs = presensiSnap.data?.docs ?? [];
                  final docs = _pertemuanFilter == 0
                      ? allDocs
                      : allDocs.where((d) {
                          final data = d.data() as Map<String, dynamic>;
                          return (data['pertemuan_ke'] ?? 1) == _pertemuanFilter;
                        }).toList();

                  if (docs.isEmpty) {
                    return Center(
                      child: Text(
                        _pertemuanFilter == 0
                            ? 'Belum ada data kehadiran untuk $_matkulDipilih.'
                            : 'Belum ada data kehadiran pada Pertemuan $_pertemuanFilter.',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    );
                  }

                  // Jika memilih Pertemuan Spesifik (1 - 16), tampilkan daftar mahasiswa pada pertemuan tersebut
                  if (_pertemuanFilter > 0) {
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Pertemuan $_pertemuanFilter (${docs.length} Mahasiswa)',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green.shade700,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => _eksporCsvMandiri('${_matkulDipilih}_P$_pertemuanFilter', docs),
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                label: const Text('Salin CSV', style: TextStyle(fontSize: 12)),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final d = docs[index].data() as Map<String, dynamic>;
                              final String email = d['email_mahasiswa'] ?? '-';
                              final String status = d['status'] ?? 'Hadir';
                              final String metode = d['metode'] ?? 'Sidik Jari + GPS';
                              final Color statusColor = status == 'Hadir' ? Colors.green : Colors.orange;

                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: statusColor.withOpacity(0.15),
                                    child: Icon(
                                      status == 'Hadir' ? Icons.check_circle : Icons.info_outline,
                                      color: statusColor,
                                    ),
                                  ),
                                  title: Text(email, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                  subtitle: Text('Metode: $metode', style: const TextStyle(fontSize: 12)),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      status,
                                      style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  }

                  // Jika memilih "Semua Pertemuan", tampilkan rekapitulasi total per mahasiswa beserta daftar nomor pertemuannya
                  final Map<String, Map<String, dynamic>> rekapMap = {};
                  for (var doc in docs) {
                    final d = doc.data() as Map<String, dynamic>;
                    final email = d['email_mahasiswa'] ?? 'unknown';
                    final status = d['status'] ?? 'Hadir';
                    final int ke = d['pertemuan_ke'] ?? 1;

                    rekapMap.putIfAbsent(email, () => {'hadir': 0, 'izin': 0, 'pertemuan': <int>[]});
                    if (status == 'Hadir') {
                      rekapMap[email]!['hadir'] += 1;
                    } else {
                      rekapMap[email]!['izin'] += 1;
                    }
                    final List<int> listP = rekapMap[email]!['pertemuan'];
                    if (!listP.contains(ke)) listP.add(ke);
                  }

                  final mahasiswaList = rekapMap.keys.toList();

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Rekap (${mahasiswaList.length} Mahasiswa)',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade700,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _eksporCsvMandiri(_matkulDipilih!, docs),
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: const Text('Salin Excel/CSV', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: mahasiswaList.length,
                          itemBuilder: (context, index) {
                            final email = mahasiswaList[index];
                            final int hadir = rekapMap[email]!['hadir'];
                            final int izin = rekapMap[email]!['izin'];
                            final List<int> listPertemuan = List<int>.from(rekapMap[email]!['pertemuan'])..sort();
                            final int persen = ((hadir / 16) * 100).round().clamp(0, 100);
                            final bool memenuhiSyaratUas = persen >= 75;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: memenuhiSyaratUas ? Colors.green.shade100 : Colors.red.shade100,
                                  child: Text(
                                    '$persen%',
                                    style: TextStyle(
                                      color: memenuhiSyaratUas ? Colors.green.shade800 : Colors.red.shade800,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                title: Text(email, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                subtitle: Text(
                                  'Hadir: $hadir • Izin/Sakit: $izin (dari 16 Pertemuan)\nPertemuan tercatat: P${listPertemuan.join(', P')}',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                isThreeLine: true,
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: memenuhiSyaratUas ? Colors.green.shade50 : Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    memenuhiSyaratUas ? 'Layak UAS' : '< 75%',
                                    style: TextStyle(
                                      color: memenuhiSyaratUas ? Colors.green : Colors.red,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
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