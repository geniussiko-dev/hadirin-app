import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminChatTab extends StatefulWidget {
  const AdminChatTab({super.key});

  @override
  State<AdminChatTab> createState() => _AdminChatTabState();
}

class _AdminChatTabState extends State<AdminChatTab> {
  void _balasLaporan(String docId, Map<String, dynamic> data) {
    final TextEditingController balasanController = TextEditingController(
      text: (data['balasan_admin'] ?? '').toString(),
    );
    String statusDipilih = (data['status'] ?? 'Diproses').toString();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text(
            'Tanggapi Laporan / Bantuan',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengirim: ${data['nama'] ?? data['email'] ?? '-'}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  (data['pesan'] ?? data['keluhan'] ?? '-').toString(),
                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: ['Menunggu', 'Diproses', 'Selesai'].contains(statusDipilih)
                      ? statusDipilih
                      : 'Diproses',
                  decoration: InputDecoration(
                    labelText: 'Status Laporan',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Menunggu', child: Text('Menunggu')),
                    DropdownMenuItem(value: 'Diproses', child: Text('Diproses')),
                    DropdownMenuItem(value: 'Selesai', child: Text('Selesai')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => statusDipilih = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: balasanController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Balasan Admin',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                await FirebaseFirestore.instance
                    .collection('laporan_bantuan')
                    .doc(docId)
                    .update({
                  'status': statusDipilih,
                  'balasan_admin': balasanController.text.trim(),
                  'updated_at': FieldValue.serverTimestamp(),
                });
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Tanggapan berhasil disimpan!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Kirim Balasan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('laporan_bantuan')
          .orderBy('created_at', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.support_agent_rounded, size: 56, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Belum Ada Laporan Masuk',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Laporan kendala atau permintaan reset perangkat dari mahasiswa/dosen akan tampil di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final String status = (data['status'] ?? 'Menunggu').toString();
            final Color badgeColor = status == 'Selesai'
                ? Colors.green
                : status == 'Diproses'
                    ? Colors.blue
                    : Colors.orange;

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                  child: const Icon(Icons.help_outline_rounded, color: Color(0xFF1E3A8A)),
                ),
                title: Text(
                  (data['judul'] ?? data['nama'] ?? 'Laporan Pengguna').toString(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: Text(
                  (data['pesan'] ?? data['keluhan'] ?? '-').toString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: badgeColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
                onTap: () => _balasLaporan(doc.id, data),
              ),
            );
          },
        );
      },
    );
  }
}