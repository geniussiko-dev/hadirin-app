import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'active_session_screen.dart'; // Menghubungkan ke layar pantauan live

class QrGeneratorScreen extends StatefulWidget {
  final String mataKuliah;
  const QrGeneratorScreen({super.key, required this.mataKuliah});

  @override
  State<QrGeneratorScreen> createState() => _QrGeneratorScreenState();
}

class _QrGeneratorScreenState extends State<QrGeneratorScreen> {
  late String _kodeSesiUnik;

  @override
  void initState() {
    super.initState();
    // Membuat kode sesi unik agar mahasiswa tidak bisa pakai QR bekas minggu lalu
    _kodeSesiUnik = 'SESI_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Sesi Presensi Aktif', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1E3A8A),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Arahkan Mahasiswa untuk Scan QR ini',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
              ),
              const SizedBox(height: 10),
              Text(
                widget.mataKuliah,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
              ),
              const SizedBox(height: 40),
              
              // Gambar QR Code
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))
                  ],
                ),
                child: QrImageView(
                  data: _kodeSesiUnik, // Data QR sesuai variabel unik
                  version: QrVersions.auto,
                  size: 250.0,
                  backgroundColor: Colors.white,
                ),
              ),
              
              const SizedBox(height: 40),
              Text('Kode Sesi: $_kodeSesiUnik', style: const TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 30),
              
              // FITUR BARU: Tombol Pantau Hadirin Live
              SizedBox(
                width: 280,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ActiveSessionScreen(
                          kodeSesi: _kodeSesiUnik, // Mengirim kode sesi yang sama
                          mataKuliah: widget.mataKuliah,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.people_alt_outlined),
                  label: const Text('PANTAU HADIRIN LIVE', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Tombol Tutup Sesi
              SizedBox(
                width: 280,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const Text('TUTUP SESI', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}