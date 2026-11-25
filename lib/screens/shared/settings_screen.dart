import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/user_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String email = FirebaseAuth.instance.currentUser?.email ?? '-';

    final List<String> timPengembang = const [
      'Wulan Montolalu (24208005)',
      'Naftali Aalung (24208015)',
      'Genius Siko (24208009)',
      'Miraycel Suoth (24208065)',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        title: const Text(
          'Informasi & Profil',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. KARTU INFORMASI PROFIL PENGGUNA
            StreamBuilder<DocumentSnapshot>(
              stream: UserService.streamProfilUser(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() as Map<String, dynamic>?;
                final String nama = data?['nama'] ??
                    (email.contains('admin') ? 'ADMINISTRATOR PTIK' : 'PENGGUNA HADIRIN');
                final String role = data?['role'] ?? (email.contains('admin') ? 'Admin' : 'Mahasiswa');
                final String nim = data?['nim'] ?? '-';
                final String nip = data?['nip'] ?? '-';
                final String semester = data?['semester'] ?? '-';
                final String prodi =
                    data?['prodi'] ?? 'Pendidikan Teknologi Informasi & Komunikasi';

                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: const Color(0xFF1E3A8A),
                            child: Text(
                              nama.isNotEmpty ? nama[0].toUpperCase() : 'H',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E3A8A).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    role.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1E3A8A),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  nama,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 26),
                      if (role == 'Mahasiswa') ...[
                        _buildInfoBaris('NIM', nim),
                        const SizedBox(height: 8),
                        _buildInfoBaris('Semester', semester),
                        const SizedBox(height: 8),
                      ] else if (role == 'Dosen') ...[
                        _buildInfoBaris('NIP', nip),
                        const SizedBox(height: 8),
                      ],
                      _buildInfoBaris('Program Studi', prodi),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 18),

            // 2. KARTU TENTANG APLIKASI & TIM PENGEMBANG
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
                  const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: Color(0xFF1E3A8A), size: 24),
                      SizedBox(width: 10),
                      Text(
                        'Tentang Aplikasi HadirIn',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'HadirIn adalah sistem presensi akademik berbasis mobile yang mengintegrasikan autentikasi biometrik, geofencing GPS dinamis, serta penguncian identitas perangkat untuk mencegah praktik titip absen.',
                    style: TextStyle(fontSize: 12.5, color: Colors.black87, height: 1.45),
                  ),
                  const Divider(height: 24),
                  _buildInfoBaris('Versi Aplikasi', 'v1.0.0 (Build 2026)'),
                  const SizedBox(height: 8),
                  _buildInfoBaris('Program Studi', 'Pendidikan TIK (PTIK)'),
                  const SizedBox(height: 8),
                  _buildInfoBaris('Institusi', 'Fakultas Teknik • UNIMA'),
                  const Divider(height: 24),
                  const Text(
                    'Tim Pengembang',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...timPengembang.map(
                    (anggota) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.person_outline_rounded, color: Color(0xFF1E3A8A), size: 19),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                anggota,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBaris(String label, String nilai) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            nilai,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}