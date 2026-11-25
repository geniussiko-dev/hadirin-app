import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MhsRiwayatTab extends StatefulWidget {
  const MhsRiwayatTab({super.key});

  @override
  State<MhsRiwayatTab> createState() => _MhsRiwayatTabState();
}

class _MhsRiwayatTabState extends State<MhsRiwayatTab> {
  String _filterMatkul = 'Semua Mata Kuliah';

  String _formatWaktu(Timestamp? ts) {
    if (ts == null) return 'Baru saja';
    final dt = ts.toDate();
    final tgl = '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    final jam = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return '$tgl • $jam WITA';
  }

  @override
  Widget build(BuildContext context) {
    final String emailUser = FirebaseAuth.instance.currentUser?.email?.toLowerCase() ?? '';

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('presensi')
          .where('email_mahasiswa', isEqualTo: emailUser)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final allDocs = snapshot.data?.docs ?? [];

        // Urutkan dari yang terbaru di sisi client agar tidak butuh Composite Index
        allDocs.sort((a, b) {
          final tsA = (a.data() as Map<String, dynamic>)['waktu_absen'] as Timestamp?;
          final tsB = (b.data() as Map<String, dynamic>)['waktu_absen'] as Timestamp?;
          if (tsA == null || tsB == null) return 0;
          return tsB.compareTo(tsA);
        });

        // Ambil daftar unik mata kuliah untuk dropdown filter
        final Set<String> daftarMatkul = {'Semua Mata Kuliah'};
        for (var doc in allDocs) {
          final mk = (doc.data() as Map<String, dynamic>)['mata_kuliah']?.toString() ?? '';
          if (mk.isNotEmpty) daftarMatkul.add(mk);
        }

        if (!daftarMatkul.contains(_filterMatkul)) {
          _filterMatkul = 'Semua Mata Kuliah';
        }

        final filteredDocs = _filterMatkul == 'Semua Mata Kuliah'
            ? allDocs
            : allDocs.where((doc) {
                final mk = (doc.data() as Map<String, dynamic>)['mata_kuliah']?.toString() ?? '';
                return mk == _filterMatkul;
              }).toList();

        return Column(
          children: [
            // Panel Filter Mata Kuliah
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Filter Riwayat Mata Kuliah',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: _filterMatkul,
                    isExpanded: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF4F6FA),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: daftarMatkul
                        .map((mk) => DropdownMenuItem(value: mk, child: Text(mk, style: const TextStyle(fontSize: 13))))
                        .toList(),
                    onChanged: (val) => setState(() => _filterMatkul = val!),
                  ),
                ],
              ),
            ),

            // Daftar Riwayat Presensi
            Expanded(
              child: filteredDocs.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history_toggle_off_rounded, size: 64, color: Colors.grey),
                          SizedBox(height: 12),
                          Text('Belum ada catatan riwayat presensi.', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredDocs.length,
                      itemBuilder: (context, index) {
                        final data = filteredDocs[index].data() as Map<String, dynamic>;
                        final String matkul = data['mata_kuliah'] ?? '-';
                        final String status = data['status'] ?? 'Hadir';
                        final int pertemuanKe = data['pertemuan_ke'] ?? 1;
                        final String jenisPertemuan = data['jenis_pertemuan'] ?? 'Perkuliahan';
                        final String metode = data['metode'] ?? 'Sidik Jari + GPS';
                        final String ketLokasi = data['keterangan_lokasi'] ?? 'Terverifikasi';
                        final Timestamp? waktuTs = data['waktu_absen'] as Timestamp?;

                        final Color badgeColor = status == 'Hadir'
                            ? Colors.green
                            : status == 'Sakit'
                                ? Colors.red
                                : Colors.orange;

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
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1E3A8A).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Pertemuan $pertemuanKe • $jenisPertemuan',
                                        style: const TextStyle(
                                          color: Color(0xFF1E3A8A),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: badgeColor.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 11),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(matkul, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(Icons.access_time_rounded, size: 14, color: Colors.grey),
                                    const SizedBox(width: 6),
                                    Text(_formatWaktu(waktuTs), style: const TextStyle(fontSize: 12, color: Colors.black87)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '$ketLokasi ($metode)',
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                        overflow: TextOverflow.ellipsis,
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
          ],
        );
      },
    );
  }
}