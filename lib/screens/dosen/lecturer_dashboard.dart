import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../shared/app_drawer.dart';
import 'dosen_sesi_tab.dart';
import 'dosen_monitoring_tab.dart';
import 'dosen_izin_tab.dart';
import 'dosen_riwayat_tab.dart';

class LecturerDashboard extends StatefulWidget {
  const LecturerDashboard({super.key});

  @override
  State<LecturerDashboard> createState() => _LecturerDashboardState();
}

class _LecturerDashboardState extends State<LecturerDashboard> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    DosenSesiTab(),
    DosenMonitoringTab(),
    DosenIzinTab(),
    DosenRiwayatTab(),
  ];

  final List<String> _titles = const [
    'Kelola Sesi Kelas',
    'Monitoring Kehadiran',
    'Persetujuan Izin',
    'Rekap & Laporan 16 Pertemuan',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        title: Text(_titles[_selectedIndex], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      drawer: AppDrawer(
        namaUser: 'DOSEN PENGAMPU',
        inisial: 'DS',
        roleLabel: 'Dosen PTIK UNIMA',
        selectedIndex: _selectedIndex,
        onSelectTab: (index) => setState(() => _selectedIndex = index),
        menuItems: [
          DrawerMenuItem(icon: Icons.play_circle_outline, title: 'Kelola Sesi Kelas', index: 0),
          DrawerMenuItem(icon: Icons.groups_outlined, title: 'Monitoring Kehadiran', index: 1),
          DrawerMenuItem(icon: Icons.assignment_turned_in_outlined, title: 'Persetujuan Izin', index: 2),
          DrawerMenuItem(icon: Icons.analytics_outlined, title: 'Rekap & Laporan', index: 3),
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('pengajuan_izin')
            .where('status_persetujuan', isEqualTo: 'Menunggu')
            .snapshots(),
        builder: (context, izinSnap) {
          final int jumlahMenunggu = izinSnap.data?.docs.length ?? 0;

          return BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: _selectedIndex,
            onTap: (index) => setState(() => _selectedIndex = index),
            selectedItemColor: const Color(0xFF1E3A8A),
            unselectedItemColor: Colors.grey,
            items: [
              const BottomNavigationBarItem(icon: Icon(Icons.fingerprint), label: 'Sesi'),
              const BottomNavigationBarItem(icon: Icon(Icons.groups), label: 'Hadir'),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: jumlahMenunggu > 0,
                  label: Text('$jumlahMenunggu'),
                  child: const Icon(Icons.mail_outline),
                ),
                label: 'Izin',
              ),
              const BottomNavigationBarItem(icon: Icon(Icons.table_chart_outlined), label: 'Rekap'),
            ],
          );
        },
      ),
    );
  }
}