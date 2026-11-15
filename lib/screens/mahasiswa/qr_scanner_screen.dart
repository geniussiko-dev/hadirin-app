import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'package:firebase_auth/firebase_auth.dart'; 

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  bool _sedangMemproses = false; 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pindai QR Kehadiran', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1E3A8A),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) async {
              if (!_sedangMemproses) {
                final List<Barcode> barcodes = capture.barcodes;
                for (final barcode in barcodes) {
                  if (barcode.rawValue != null) {
                    setState(() {
                      _sedangMemproses = true; 
                    });
                    
                    final String kodeSesiQr = barcode.rawValue!;
                    await _simpanKehadiranKeDatabase(kodeSesiQr);
                    break;
                  }
                }
              }
            },
          ),
          
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: _sedangMemproses ? Colors.grey : Colors.green, width: 4),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          
          if (_sedangMemproses)
            const Center(
              child: CircularProgressIndicator(color: Colors.green, strokeWidth: 6),
            ),
          
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _sedangMemproses ? 'Menyimpan data ke server...' : 'Arahkan kamera ke QR Code Dosen',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Future<void> _simpanKehadiranKeDatabase(String kodeSesi) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final emailMahasiswa = user?.email ?? 'tidak_diketahui@unima.ac.id';

      await FirebaseFirestore.instance.collection('presensi').add({
        'kode_sesi': kodeSesi,
        'email_mahasiswa': emailMahasiswa,
        'waktu_absen': FieldValue.serverTimestamp(), 
        'status': 'Hadir',
      });

      if (!mounted) return;
      _tampilkanNotifikasiBerhasil(kodeSesi);

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan presensi. Coba lagi!'), backgroundColor: Colors.red),
      );
      setState(() {
        _sedangMemproses = false; 
      });
    }
  }

  void _tampilkanNotifikasiBerhasil(String dataQr) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 30),
              SizedBox(width: 10),
              Text('Absen Berhasil!', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text('Kehadiran Anda sudah tersimpan di database.\n\nKode Sesi: $dataQr'),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(context); 
                Navigator.pop(context); 
              },
              child: const Text('KEMBALI KE BERANDA'),
            ),
          ],
        );
      },
    );
  }
}