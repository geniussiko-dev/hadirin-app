import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/user_service.dart';
import '../shared/app_drawer.dart';
import 'mhs_home_tab.dart';
import 'mhs_jadwal_tab.dart';
import 'mhs_riwayat_tab.dart';
import 'mhs_profil_tab.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    MhsHomeTab(),
    MhsJadwalTab(),
    MhsRiwayatTab(),
    MhsProfilTab(),
  ];

  final List<String> _titles = const [
    'Dashboard',
    'Jadwal Kuliah',
    'Riwayat Absensi',
    'Profil Mahasiswa',
  ];

  @override
  Widget build(BuildContext context) {
    final String emailFallback = FirebaseAuth.instance.currentUser?.email?.split('@')[0].toUpperCase() ?? 'MAHASISWA';

    return StreamBuilder<DocumentSnapshot>(
      stream: UserService.streamProfilUser(),
      builder: (context, snapshot) {
        final dataUser = snapshot.data?.data() as Map<String, dynamic>?;
        final String namaUser = (dataUser?['nama'] ?? emailFallback).toString().toUpperCase();
        final String roleLabel = dataUser?['role'] ?? 'Mahasiswa';
        final String inisial = UserService.buatInisial(namaUser);

        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: AppBar(
            backgroundColor: const Color(0xFF1E3A8A),
            title: Text(_titles[_selectedIndex], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.red.shade700,
                  child: Text(inisial, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
          drawer: AppDrawer(
            namaUser: namaUser,
            inisial: inisial,
            roleLabel: roleLabel,
            selectedIndex: _selectedIndex,
            onSelectTab: (index) => setState(() => _selectedIndex = index),
            menuItems: [
              DrawerMenuItem(icon: Icons.dashboard_rounded, title: 'Dashboard', index: 0),
              DrawerMenuItem(icon: Icons.calendar_today_outlined, title: 'Jadwal Kuliah', index: 1),
              DrawerMenuItem(icon: Icons.fact_check_outlined, title: 'Riwayat Absensi', index: 2),
              DrawerMenuItem(icon: Icons.person_outline, title: 'Profil', index: 3),
            ],
          ),
          body: _pages[_selectedIndex],
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) => setState(() => _selectedIndex = index),
            type: BottomNavigationBarType.fixed,
            selectedItemColor: const Color(0xFF1E3A8A),
            unselectedItemColor: Colors.grey,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
              BottomNavigationBarItem(icon: Icon(Icons.calendar_month), label: 'Jadwal'),
              BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Absensi'),
              BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
            ],
          ),
        );
      },
    );
  }
}