import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/user_service.dart';
import '../../services/device_service.dart';
import '../shared/change_password_screen.dart';
import '../shared/help_chat_screen.dart';
import '../login_screen.dart';

class MhsProfilTab extends StatefulWidget {
  const MhsProfilTab({super.key});

  @override
  State<MhsProfilTab> createState() => _MhsProfilTabState();
}

class _MhsProfilTabState extends State<MhsProfilTab> {
  String _deviceId = 'Memuat ID perangkat...';

  @override
  void initState() {
    super.initState();
    _muatDeviceId();
  }

  Future<void> _muatDeviceId() async {
    final id = await DeviceService.getUniqueDeviceId();
    if (mounted) setState(() => _deviceId = id);
  }

  Future<void> _konfirmasiLogout() async {
    final bool? keluar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Keluar', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Apakah Anda yakin ingin keluar dari akun HadirIn?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (keluar == true && mounted) {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final String email = FirebaseAuth.instance.currentUser?.email ?? '-';

    return StreamBuilder<DocumentSnapshot>(
      stream: UserService.streamProfilUser(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>?;
        final String nama = data?['nama'] ?? 'MAHASISWA PTIK';
        final String nim = data?['nim'] ?? '-';
        final String semester = data?['semester'] ?? '-';
        final String prodi = data?['prodi'] ?? 'Pendidikan Teknologi Informasi & Komunikasi';

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Kartu Identitas Mahasiswa (E-KTM)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFF2563EB)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E3A8A).withOpacity(0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      child: const Icon(Icons.person_rounded, size: 42, color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      nama,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text('NIM: $nim • Semester $semester', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        prodi,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Detail Akun & Device ID
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.email_outlined, color: Color(0xFF1E3A8A)),
                      title: const Text('Email Institusi', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      subtitle: Text(email, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.smartphone_rounded, color: Color(0xFF1E3A8A)),
                      title: const Text('ID Perangkat Aktif (Anti-Titip Absen)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      subtitle: Text(_deviceId, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Menu Bantuan, Ubah Kata Sandi & Logout
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.support_agent_rounded, color: Color(0xFF1E3A8A)),
                      title: const Text('Chat Bantuan Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: const Text('Laporkan fitur atau kendala teknis', style: TextStyle(fontSize: 11)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => HelpChatScreen(
                            targetEmailUser: email.toLowerCase(),
                            targetNamaUser: nama,
                            targetRoleUser: 'Mahasiswa',
                            isAdminView: false,
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.lock_reset_rounded, color: Color(0xFF1E3A8A)),
                      title: const Text('Ubah Kata Sandi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.logout_rounded, color: Colors.red),
                      title: const Text('Keluar dari Akun', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.red)),
                      onTap: _konfirmasiLogout,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}