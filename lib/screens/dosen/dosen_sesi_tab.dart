import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DosenSesiTab extends StatefulWidget {
  const DosenSesiTab({super.key});

  @override
  State<DosenSesiTab> createState() => _DosenSesiTabState();
}

class _DosenSesiTabState extends State<DosenSesiTab> {
  String? _kodeMkDipilih;
  String _namaMkDipilih = '';
  String _semesterMkDipilih = '';
  String _jamMkDipilih = '';
  int _pertemuanKe = 1;
  String _modeKelas = 'Luring';

  String _labelPertemuan(int ke) {
    if (ke == 8) return 'Pertemuan 8 (UTS)';
    if (ke == 16) return 'Pertemuan 16 (UAS)';
    return 'Pertemuan $ke';
  }

  String _jenisPertemuan(int ke) {
    if (ke == 8) return 'UTS';
    if (ke == 16) return 'UAS';
    return 'Perkuliahan';
  }

  // Generate 6 digit kode token acak unik untuk tiap MK & pertemuan
  String _generateTokenKelas() {
    final random = Random.secure();
    final int angka = 100000 + random.nextInt(900000);
    return angka.toString();
  }

  Future<void> _bukaSesiPresensi() async {
    if (_kodeMkDipilih == null || _namaMkDipilih.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih mata kuliah terlebih dahulu!'), backgroundColor: Colors.red),
      );
      return;
    }

    final String kodeSesi = 'SESI_${DateTime.now().millisecondsSinceEpoch}';
    final String emailDosen = FirebaseAuth.instance.currentUser?.email ?? '';
    final String tokenKelas = _generateTokenKelas();

    await FirebaseFirestore.instance.collection('sesi_aktif').doc(kodeSesi).set({
      'kode_sesi': kodeSesi,
      'kode_mk': _kodeMkDipilih,
      'mata_kuliah': _namaMkDipilih,
      'semester': _semesterMkDipilih,
      'email_dosen': emailDosen,
      'pertemuan_ke': _pertemuanKe,
      'jenis_pertemuan': _jenisPertemuan(_pertemuanKe),
      'mode_kelas': _modeKelas,
      'token_kelas': tokenKelas,
      'status': 'aktif',
      'waktu_buka': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sesi $_namaMkDipilih dibuka! Token Kelas: $tokenKelas'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _acakUlangToken(String docId) async {
    final String tokenBaru = _generateTokenKelas();
    await FirebaseFirestore.instance.collection('sesi_aktif').doc(docId).update({
      'token_kelas': tokenBaru,
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Token kelas diperbarui menjadi: $tokenBaru'),
        backgroundColor: const Color(0xFF1E3A8A),
      ),
    );
  }

  Future<void> _tutupSesiPresensi(String docId) async {
    await FirebaseFirestore.instance.collection('sesi_aktif').doc(docId).update({
      'status': 'selesai',
      'waktu_tutup': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sesi presensi ditutup & diarsipkan.'), backgroundColor: Colors.orange),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String emailDosen = FirebaseAuth.instance.currentUser?.email?.toLowerCase() ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Buka Sesi Perkuliahan',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                ),
                const SizedBox(height: 14),

                // Pilih Mata Kuliah
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('mata_kuliah')
                      .where('email_dosen', isEqualTo: emailDosen)
                      .snapshots(),
                  builder: (context, snapshot) {
                    final docs = snapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const Text(
                        'Belum ada mata kuliah yang di-plot Admin untuk akun Anda.',
                        style: TextStyle(color: Colors.orange, fontSize: 13),
                      );
                    }

                    return DropdownButtonFormField<String>(
                      value: _kodeMkDipilih,
                      isExpanded: true,
                      hint: const Text('Pilih Mata Kuliah Ampuan'),
                      decoration: const InputDecoration(
                        labelText: 'Mata Kuliah',
                        border: OutlineInputBorder(),
                      ),
                      items: docs.map((doc) {
                        final d = doc.data() as Map<String, dynamic>;
                        return DropdownMenuItem<String>(
                          value: doc.id,
                          child: Text(
                            '${d['nama_matkul']} (Sem. ${d['semester']})',
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        final terpilih = docs.firstWhere((d) => d.id == val);
                        final data = terpilih.data() as Map<String, dynamic>;
                        setState(() {
                          _kodeMkDipilih = val;
                          _namaMkDipilih = data['nama_matkul'] ?? '';
                          _semesterMkDipilih = data['semester'] ?? '';
                          _jamMkDipilih = data['jam'] ?? '';
                        });
                      },
                    );
                  },
                ),
                if (_jamMkDipilih.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Jadwal MK Terdaftar: $_jamMkDipilih',
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF1E3A8A), fontWeight: FontWeight.w600),
                  ),
                ],
                const SizedBox(height: 14),

                // Pilih Pertemuan 1 - 16
                DropdownButtonFormField<int>(
                  value: _pertemuanKe,
                  decoration: const InputDecoration(
                    labelText: 'Pertemuan Perkuliahan',
                    border: OutlineInputBorder(),
                  ),
                  items: List.generate(16, (i) => i + 1).map((ke) {
                    final bool isUjian = ke == 8 || ke == 16;
                    return DropdownMenuItem<int>(
                      value: ke,
                      child: Text(
                        _labelPertemuan(ke),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isUjian ? FontWeight.bold : FontWeight.normal,
                          color: isUjian ? const Color(0xFF1E3A8A) : Colors.black87,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _pertemuanKe = val!),
                ),
                const SizedBox(height: 14),

                // Pilihan Mode Perkuliahan: Luring vs Daring
                const Text('Metode Perkuliahan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Luring (Kampus)')),
                        selected: _modeKelas == 'Luring',
                        selectedColor: const Color(0xFF1E3A8A),
                        labelStyle: TextStyle(
                          color: _modeKelas == 'Luring' ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) => setState(() => _modeKelas = 'Luring'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Daring (Online)')),
                        selected: _modeKelas == 'Daring',
                        selectedColor: Colors.teal.shade700,
                        labelStyle: TextStyle(
                          color: _modeKelas == 'Daring' ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) => setState(() => _modeKelas = 'Daring'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.vpn_key_rounded, size: 18, color: Color(0xFF1E3A8A)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Sistem otomatis membuat 6-digit Token Kelas unik yang hanya tampil di layar Anda.',
                          style: TextStyle(fontSize: 11.5, color: Color(0xFF1E3A8A)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _bukaSesiPresensi,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text('BUKA ${_labelPertemuan(_pertemuanKe).toUpperCase()}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _modeKelas == 'Daring' ? Colors.teal.shade700 : const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Sesi Anda yang Sedang Aktif', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),

          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('sesi_aktif')
                .where('email_dosen', isEqualTo: emailDosen)
                .where('status', isEqualTo: 'aktif')
                .snapshots(),
            builder: (context, snapshot) {
              final sesiDocs = snapshot.data?.docs ?? [];
              if (sesiDocs.isEmpty) {
                return const Text('Tidak ada sesi yang sedang dibuka.', style: TextStyle(color: Colors.grey));
              }

              return Column(
                children: sesiDocs.map((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  final int ke = d['pertemuan_ke'] ?? 1;
                  final String jenis = d['jenis_pertemuan'] ?? 'Perkuliahan';
                  final String mode = d['mode_kelas'] ?? 'Luring';
                  final String tokenKelas = (d['token_kelas'] ?? '------').toString();

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${d['mata_kuliah']} ($mode)',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Pertemuan ke-$ke ($jenis)',
                                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => _tutupSesiPresensi(doc.id),
                                child: const Text('Tutup Sesi'),
                              ),
                            ],
                          ),
                          const Divider(height: 22),

                          // Kotak Token Kelas Eksklusif Dosen
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'TOKEN KELAS (BERIKAN KE MAHASISWA)',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      tokenKelas,
                                      style: const TextStyle(
                                        color: Colors.amber,
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 6,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: 'Salin Token',
                                      onPressed: () {
                                        Clipboard.setData(ClipboardData(text: tokenKelas));
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Token disalin!'), duration: Duration(seconds: 1)),
                                        );
                                      },
                                      icon: const Icon(Icons.copy_rounded, color: Colors.white),
                                    ),
                                    IconButton(
                                      tooltip: 'Acak Ulang Token',
                                      onPressed: () => _acakUlangToken(doc.id),
                                      icon: const Icon(Icons.refresh_rounded, color: Colors.amber),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}