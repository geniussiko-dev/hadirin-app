import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../shared/app_drawer.dart';
import 'admin_home_tab.dart';
import 'admin_users_tab.dart';
import 'admin_matkul_tab.dart';
import 'admin_chat_tab.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    AdminHomeTab(),
    AdminUsersTab(),
    AdminMatkulTab(),
    AdminChatTab(),
  ];

  final List<String> _titles = const [
    'Dasbor Admin PTIK',
    'Manajemen Pengguna',
    'Plotting Mata Kuliah',
    'Pusat Bantuan & Laporan',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      drawer: AppDrawer(
        namaUser: 'ADMINISTRATOR PTIK',
        inisial: 'AD',
        roleLabel: 'Admin Sistem HadirIn',
        selectedIndex: _selectedIndex,
        onSelectTab: (index) => setState(() => _selectedIndex = index),
        menuItems: [
          DrawerMenuItem(icon: Icons.dashboard_outlined, title: 'Dasbor & Geofencing', index: 0),
          DrawerMenuItem(icon: Icons.people_outline, title: 'Manajemen Pengguna', index: 1),
          DrawerMenuItem(icon: Icons.menu_book_outlined, title: 'Plotting Mata Kuliah', index: 2),
          DrawerMenuItem(icon: Icons.support_agent_outlined, title: 'Chat Bantuan', index: 3),
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bantuan_chat')
            .where('belum_dibaca_admin', isEqualTo: true)
            .snapshots(),
        builder: (context, chatSnap) {
          final int jumlahPesanBaru = chatSnap.data?.docs.length ?? 0;

          return BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: _selectedIndex,
            onTap: (index) => setState(() => _selectedIndex = index),
            selectedItemColor: const Color(0xFF1E3A8A),
            unselectedItemColor: Colors.grey,
            items: [
              const BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Beranda'),
              const BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Pengguna'),
              const BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'Mata Kuliah'),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: jumlahPesanBaru > 0,
                  label: Text('$jumlahPesanBaru'),
                  child: const Icon(Icons.support_agent_rounded),
                ),
                label: 'Bantuan',
              ),
            ],
          );
        },
      ),
    );
  }
}