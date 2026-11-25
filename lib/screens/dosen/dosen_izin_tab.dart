import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DosenIzinTab extends StatelessWidget {
  const DosenIzinTab({super.key});

  Future<void> _prosesPersetujuan(
    BuildContext context,
    String docId,
    Map<String, dynamic> dataIzin,
    String keputusan, // 'Disetujui' atau 'Ditolak'
  ) async {
    await FirebaseFirestore.instance.collection('pengajuan_izin').doc(docId).update({
      'status_persetujuan': keputusan,
      'diproses_pada': FieldValue.serverTimestamp(),
    });

    // Jika disetujui, otomatis catat ke koleksi presensi agar terhitung di rekap
    if (keputusan == 'Disetujui') {
      await FirebaseFirestore.instance.collection('presensi').add({
        'kode_sesi': 'IZIN_${DateTime.now().millisecondsSinceEpoch}',
        'mata_kuliah': dataIzin['mata_kuliah'] ?? '-',
        'email_mahasiswa': dataIzin['email_mahasiswa'] ?? '-',
        'device_id': 'APPROVED_BY_DOSEN',
        'waktu_absen': FieldValue.serverTimestamp(),
        'metode': 'Persetujuan Dosen',
        'status': dataIzin['jenis'] ?? 'Izin', // 'Izin' atau 'Sakit'
        'keterangan_lokasi': 'Disetujui Dosen (${dataIzin['alasan'] ?? '-'})',
      });
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pengajuan mahasiswa telah $keputusan.'),
          backgroundColor: keputusan == 'Disetujui' ? Colors.green : Colors.red,
        ),
      );
    }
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
        final List<String> matkulDosen = (mkSnap.data?.docs ?? [])
            .map((d) => (d.data() as Map<String, dynamic>)['nama_matkul'].toString())
            .toList();

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('pengajuan_izin')
              .orderBy('waktu_pengajuan', descending: true)
              .snapshots(),
          builder: (context, izinSnap) {
            if (izinSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final semuaIzin = izinSnap.data?.docs ?? [];
            // Filter hanya pengajuan untuk mata kuliah yang diampu dosen ini (atau semua jika belum ada MK)
            final daftarIzin = matkulDosen.isEmpty
                ? semuaIzin
                : semuaIzin.where((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    return matkulDosen.contains(d['mata_kuliah']);
                  }).toList();

            if (daftarIzin.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.mark_email_read_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('Belum ada pengajuan izin atau sakit.', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: daftarIzin.length,
              itemBuilder: (context, index) {
                final doc = daftarIzin[index];
                final data = doc.data() as Map<String, dynamic>;
                final String status = data['status_persetujuan'] ?? 'Menunggu';
                final String jenis = data['jenis'] ?? 'Izin';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                data['email_mahasiswa'] ?? '-',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: jenis == 'Sakit' ? Colors.red.shade50 : Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                jenis,
                                style: TextStyle(
                                  color: jenis == 'Sakit' ? Colors.red : Colors.orange.shade800,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Mata Kuliah: ${data['mata_kuliah'] ?? '-'}',
                          style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1E3A8A), fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text('Alasan: ${data['alasan'] ?? '-'}', style: const TextStyle(fontSize: 13)),
                        const SizedBox(height: 12),
                        if (status == 'Menunggu')
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                                  onPressed: () => _prosesPersetujuan(context, doc.id, data, 'Ditolak'),
                                  icon: const Icon(Icons.close, size: 18),
                                  label: const Text('Tolak'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () => _prosesPersetujuan(context, doc.id, data, 'Disetujui'),
                                  icon: const Icon(Icons.check, size: 18),
                                  label: const Text('Setujui'),
                                ),
                              ),
                            ],
                          )
                        else
                          Row(
                            children: [
                              Icon(
                                status == 'Disetujui' ? Icons.check_circle : Icons.cancel,
                                color: status == 'Disetujui' ? Colors.green : Colors.red,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Status: $status',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: status == 'Disetujui' ? Colors.green : Colors.red,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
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