import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../shared/help_chat_screen.dart';

class AdminChatTab extends StatefulWidget {
  const AdminChatTab({super.key});

  @override
  State<AdminChatTab> createState() => _AdminChatTabState();
}

class _AdminChatTabState extends State<AdminChatTab> {
  String _filterRole = 'Semua';

  String _formatWaktu(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate();
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filter Peran Pengirim
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          color: Colors.white,
          child: Row(
            children: ['Semua', 'Mahasiswa', 'Dosen'].map((role) {
              final bool selected = _filterRole == role;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(
                    role,
                    style: TextStyle(
                      fontSize: 12,
                      color: selected ? Colors.white : Colors.black87,
                    ),
                  ),
                  selected: selected,
                  selectedColor: const Color(0xFF1E3A8A),
                  onSelected: (_) => setState(() => _filterRole = role),
                ),
              );
            }).toList(),
          ),
        ),

        // Daftar Tiket Chat Masuk
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('bantuan_chat')
                .orderBy('waktu_update', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];
              final filteredDocs = _filterRole == 'Semua'
                  ? docs
                  : docs.where((d) {
                      final data = d.data() as Map<String, dynamic>;
                      return (data['role_user'] ?? '') == _filterRole;
                    }).toList();

              if (filteredDocs.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.support_agent_rounded, size: 64, color: Colors.grey),
                      SizedBox(height: 12),
                      Text(
                        'Belum ada pesan kendala masuk.',
                        style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredDocs.length,
                itemBuilder: (context, index) {
                  final doc = filteredDocs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final String emailUser = data['email_user'] ?? doc.id;
                  final String namaUser = data['nama_user'] ?? emailUser;
                  final String roleUser = data['role_user'] ?? 'Mahasiswa';
                  final String pesanTerakhir = data['pesan_terakhir'] ?? '-';
                  final bool belumDibaca = data['belum_dibaca_admin'] ?? false;
                  final Timestamp? waktuTs = data['waktu_update'] as Timestamp?;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: belumDibaca
                          ? const BorderSide(color: Color(0xFF2563EB), width: 1.5)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      leading: CircleAvatar(
                        backgroundColor:
                            roleUser == 'Dosen' ? Colors.indigo : const Color(0xFF1E3A8A),
                        child: Icon(
                          roleUser == 'Dosen' ? Icons.school : Icons.person,
                          color: Colors.white,
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              namaUser,
                              style: TextStyle(
                                fontWeight: belumDibaca ? FontWeight.w900 : FontWeight.bold,
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            _formatWaktu(waktuTs),
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Text(
                            '$roleUser • $emailUser',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF1E3A8A)),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            pesanTerakhir,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: belumDibaca ? FontWeight.bold : FontWeight.normal,
                              color: belumDibaca ? Colors.black87 : Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                      trailing: belumDibaca
                          ? const CircleAvatar(
                              radius: 6,
                              backgroundColor: Colors.red,
                            )
                          : const Icon(Icons.chevron_right, color: Colors.grey),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => HelpChatScreen(
                              targetEmailUser: emailUser,
                              targetNamaUser: namaUser,
                              targetRoleUser: roleUser,
                              isAdminView: true,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}