import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HelpChatScreen extends StatefulWidget {
  final String targetEmailUser; // Email Mahasiswa/Dosen pemilik tiket chat
  final String targetNamaUser;
  final String targetRoleUser;
  final bool isAdminView; // true jika dibuka oleh Admin, false jika Mahasiswa/Dosen

  const HelpChatScreen({
    super.key,
    required this.targetEmailUser,
    required this.targetNamaUser,
    required this.targetRoleUser,
    this.isAdminView = false,
  });

  @override
  State<HelpChatScreen> createState() => _HelpChatScreenState();
}

class _HelpChatScreenState extends State<HelpChatScreen> {
  final TextEditingController _pesanController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _sedangMengirim = false;

  @override
  void initState() {
    super.initState();
    if (widget.isAdminView) {
      _tandaiSudahDibacaAdmin();
    }
  }

  Future<void> _tandaiSudahDibacaAdmin() async {
    final docRef = FirebaseFirestore.instance
        .collection('bantuan_chat')
        .doc(widget.targetEmailUser);
    final doc = await docRef.get();
    if (doc.exists) {
      await docRef.update({'belum_dibaca_admin': false});
    }
  }

  Future<void> _kirimPesan() async {
    final String teks = _pesanController.text.trim();
    if (teks.isEmpty || _sedangMengirim) return;

    setState(() => _sedangMengirim = true);
    _pesanController.clear();

    final String emailPengirim =
        FirebaseAuth.instance.currentUser?.email?.toLowerCase() ?? widget.targetEmailUser;
    final String peranPengirim = widget.isAdminView ? 'Admin' : widget.targetRoleUser;

    try {
      final docUtamaRef = FirebaseFirestore.instance
          .collection('bantuan_chat')
          .doc(widget.targetEmailUser);

      // 1. Perbarui metadata ruang chat (untuk daftar inbox Admin)
      await docUtamaRef.set({
        'email_user': widget.targetEmailUser,
        'nama_user': widget.targetNamaUser,
        'role_user': widget.targetRoleUser,
        'pesan_terakhir': teks,
        'pengirim_terakhir': peranPengirim,
        'waktu_update': FieldValue.serverTimestamp(),
        'belum_dibaca_admin': !widget.isAdminView,
      }, SetOptions(merge: true));

      // 2. Tambahkan pesan ke sub-koleksi pesan
      await docUtamaRef.collection('pesan').add({
        'teks': teks,
        'email_pengirim': emailPengirim,
        'peran_pengirim': peranPengirim,
        'waktu': FieldValue.serverTimestamp(),
      });

      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } finally {
      if (mounted) setState(() => _sedangMengirim = false);
    }
  }

  String _formatJam(Timestamp? ts) {
    if (ts == null) return '...';
    final dt = ts.toDate();
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _pesanController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isAdminView ? widget.targetNamaUser : 'Pusat Bantuan Admin',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              widget.isAdminView
                  ? '${widget.targetRoleUser} • ${widget.targetEmailUser}'
                  : 'Laporkan kendala absensi / sistem PTIK',
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Banner Info Kendala
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.amber.shade50,
            child: Row(
              children: [
                Icon(Icons.support_agent_rounded, color: Colors.amber.shade900, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.isAdminView
                        ? 'Balas pesan untuk membantu kendala teknis pengguna.'
                        : 'Sampaikan kendala GPS, sidik jari, atau akun Anda langsung ke Admin.',
                    style: TextStyle(fontSize: 11, color: Colors.amber.shade900),
                  ),
                ),
              ],
            ),
          ),

          // Daftar Gelembung Pesan Real-Time
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('bantuan_chat')
                  .doc(widget.targetEmailUser)
                  .collection('pesan')
                  .orderBy('waktu', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final pesanDocs = snapshot.data?.docs ?? [];
                if (pesanDocs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_bubble_outline_rounded, size: 56, color: Colors.grey),
                          SizedBox(height: 12),
                          Text(
                            'Belum ada percakapan',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Tuliskan kendala yang Anda alami di bawah untuk terhubung dengan Admin.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: pesanDocs.length,
                  itemBuilder: (context, index) {
                    final data = pesanDocs[index].data() as Map<String, dynamic>;
                    final String teks = data['teks'] ?? '';
                    final String peranPengirim = data['peran_pengirim'] ?? '';
                    final Timestamp? waktuTs = data['waktu'] as Timestamp?;

                    final bool adalahSaya = widget.isAdminView
                        ? peranPengirim == 'Admin'
                        : peranPengirim != 'Admin';

                    return Align(
                      alignment: adalahSaya ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.76,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: adalahSaya ? const Color(0xFF1E3A8A) : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(adalahSaya ? 16 : 4),
                            bottomRight: Radius.circular(adalahSaya ? 4 : 16),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment:
                              adalahSaya ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: [
                            if (!adalahSaya)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  peranPengirim,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2563EB),
                                  ),
                                ),
                              ),
                            Text(
                              teks,
                              style: TextStyle(
                                color: adalahSaya ? Colors.white : Colors.black87,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatJam(waktuTs),
                              style: TextStyle(
                                fontSize: 10,
                                color: adalahSaya ? Colors.white70 : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Input Ketik Pesan
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pesanController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _kirimPesan(),
                      decoration: InputDecoration(
                        hintText: 'Tulis pesan kendala di sini...',
                        hintStyle: const TextStyle(fontSize: 13),
                        filled: true,
                        fillColor: const Color(0xFFF4F6FA),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF1E3A8A),
                    radius: 23,
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      onPressed: _kirimPesan,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}