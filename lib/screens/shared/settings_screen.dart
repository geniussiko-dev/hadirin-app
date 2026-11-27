import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/user_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String emailUser = currentUser?.email ?? '-';

    final List<String> timPengembang = const [
      'Wulan Montolalu (24208005)',
      'Naftali Aalung (24208015)',
      'Genius Siko (24208009)',
      'Miraycel Suoth (24208065)',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F2557),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Informasi & Profil',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Kartu Profil Pengguna
            StreamBuilder<DocumentSnapshot>(
              stream: UserService.streamProfilUser(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() as Map<String, dynamic>?;
                final String nama = (data?['nama'] ?? 'Pengguna HadirIn').toString();
                final String role = (data?['role'] ?? 'Pengguna').toString().toUpperCase();
                final String nim = (data?['nim'] ?? '').toString();
                final String nip = (data?['nip'] ?? '').toString();
                final String semester = (data?['semester'] ?? '').toString();

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: const Color(0xFF1E3A8A),
                            child: Text(
                              nama.isNotEmpty ? nama[0].toUpperCase() : 'H',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nama,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  emailUser,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E3A8A).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              role,
                              style: const TextStyle(
                                color: Color(0xFF1E3A8A),
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(height: 1),
                      const SizedBox(height: 14),
                      if (nim.isNotEmpty) ...[
                        _buildInfoRow('NIM', nim),
                        const SizedBox(height: 8),
                      ],
                      if (nip.isNotEmpty) ...[
                        _buildInfoRow('NIP', nip),
                        const SizedBox(height: 8),
                      ],
                      if (semester.isNotEmpty) ...[
                        _buildInfoRow('Semester', 'Semester $semester'),
                        const SizedBox(height: 8),
                      ],
                      _buildInfoRow(
                        'Program Studi',
                        'Pendidikan Teknologi Informasi & Komunikasi',
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 18),

            // 2. Kartu Tentang Aplikasi HadirIn & Tim Pengembang
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFF1E3A8A),
                        size: 22,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Tentang Aplikasi HadirIn',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'HadirIn adalah sistem presensi akademik berbasis mobile yang mengintegrasikan autentikasi biometrik, geofencing GPS dinamis, serta penguncian identitas perangkat untuk mencegah praktik titip absen.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.black87,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildInfoRow('Versi Aplikasi', 'v1.0.0 (Build 2026)'),
                  const SizedBox(height: 8),
                  _buildInfoRow('Program Studi', 'Pendidikan TIK (PTIK)'),
                  const SizedBox(height: 8),
                  _buildInfoRow('Institusi', 'Fakultas Teknik • UNIMA'),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  const Text(
                    'Tim Pengembang',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...timPengembang.map(
                    (anggota) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.person_outline_rounded,
                            size: 18,
                            color: Color(0xFF1E3A8A),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              anggota,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF111827),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  _buildInfoRow('Mata Kuliah', 'Pemrograman Perangkat Bergerak'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
        ),
      ],
    );
  }
}