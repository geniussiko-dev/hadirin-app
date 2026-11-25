import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'settings_screen.dart';
import 'change_password_screen.dart';
import '../login_screen.dart';

class DrawerMenuItem {
  final IconData icon;
  final String title;
  final int index;

  DrawerMenuItem({
    required this.icon,
    required this.title,
    required this.index,
  });
}

class AppDrawer extends StatelessWidget {
  final String namaUser;
  final String inisial;
  final String roleLabel;
  final int selectedIndex;
  final Function(int) onSelectTab;
  final List<DrawerMenuItem> menuItems;

  const AppDrawer({
    super.key,
    required this.namaUser,
    required this.inisial,
    required this.roleLabel,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.menuItems,
  });

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final String email = FirebaseAuth.instance.currentUser?.email ?? '-';

    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFF2563EB)],
              ),
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                inisial,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
            ),
            accountName: Text(
              namaUser,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            accountEmail: Text(
              '$roleLabel • $email',
              style: const TextStyle(fontSize: 11.5),
            ),
          ),

          // Daftar Tab Utama
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                ...menuItems.map((item) {
                  final bool isSelected = selectedIndex == item.index;
                  return ListTile(
                    leading: Icon(
                      item.icon,
                      color: isSelected ? const Color(0xFF1E3A8A) : Colors.grey.shade700,
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? const Color(0xFF1E3A8A) : Colors.black87,
                      ),
                    ),
                    selected: isSelected,
                    selectedTileColor: const Color(0xFF1E3A8A).withOpacity(0.08),
                    onTap: () {
                      Navigator.pop(context);
                      onSelectTab(item.index);
                    },
                  );
                }),

                const Divider(),

                // Pintasan Ubah Kata Sandi
                ListTile(
                  leading: const Icon(Icons.lock_reset_rounded, color: Color(0xFF1E3A8A)),
                  title: const Text('Ubah Kata Sandi'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
                    );
                  },
                ),

                // Halaman Informasi & Profil
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded, color: Color(0xFF1E3A8A)),
                  title: const Text('Informasi & Tim Pengembang'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    );
                  },
                ),
              ],
            ),
          ),

          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text(
              'Keluar (Logout)',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            onTap: () => _logout(context),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}