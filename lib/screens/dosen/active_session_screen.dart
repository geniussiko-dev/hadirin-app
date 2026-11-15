import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ActiveSessionScreen extends StatelessWidget {
  final String kodeSesi;
  final String mataKuliah;

  const ActiveSessionScreen({super.key, required this.kodeSesi, required this.mataKuliah});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Pantauan Sesi Live', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1E3A8A),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mataKuliah, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 5),
                Text('Kode Sesi: $kodeSesi', style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          
          // StreamBuilder untuk membaca database Firebase secara Real-time
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('presensi')
                  .where('kode_sesi', isEqualTo: kodeSesi) // Hanya tampilkan yang kodenya cocok
                  .orderBy('waktu_absen', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const Center(child: Text('Terjadi kesalahan saat memuat data.'));
                }

                final dataPresensi = snapshot.data?.docs ?? [];
                
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Mahasiswa Hadir:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(20)),
                            child: Text('${dataPresensi.length} Orang', style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: dataPresensi.isEmpty
                          ? const Center(child: Text('Belum ada mahasiswa yang absen', style: TextStyle(color: Colors.grey)))
                          : ListView.builder(
                              itemCount: dataPresensi.length,
                              itemBuilder: (context, index) {
                                final data = dataPresensi[index].data() as Map<String, dynamic>;
                                final email = data['email_mahasiswa'] ?? 'Tidak diketahui';
                                
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                                  child: ListTile(
                                    leading: const CircleAvatar(backgroundColor: Color(0xFF1E3A8A), child: Icon(Icons.person, color: Colors.white)),
                                    title: Text(email, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    subtitle: const Text('Status: Hadir', style: TextStyle(color: Colors.green)),
                                    trailing: const Icon(Icons.check_circle, color: Colors.green),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}