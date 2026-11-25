import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String? emailAwal;
  const ForgotPasswordScreen({super.key, this.emailAwal});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController _emailController;
  bool _sedangMengirim = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.emailAwal ?? '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _kirimTautanReset() async {
    final String email = _emailController.text.trim().toLowerCase();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan alamat email kampus yang valid!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _sedangMengirim = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.mark_email_read_rounded, color: Colors.green, size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text('Tautan Terkirim', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              ),
            ],
          ),
          content: Text(
            'Tautan pengaturan ulang kata sandi telah dikirim ke:\n$email\n\nSilakan periksa kotak masuk (Inbox) atau folder Spam email Anda.',
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
    } on FirebaseAuthException catch (e) {
      String pesan = 'Gagal mengirim tautan reset sandi.';
      if (e.code == 'user-not-found') {
        pesan = 'Email tersebut tidak terdaftar di sistem.';
      } else if (e.code == 'invalid-email') {
        pesan = 'Format email tidak valid.';
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesan), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangMengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        title: const Text('Lupa Kata Sandi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.lock_person_rounded, color: Color(0xFF1E3A8A), size: 28),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text('Pemulihan Kata Sandi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Masukkan email akun HadirIn Anda. Sistem akan mengirimkan tautan untuk membuat kata sandi baru.',
                style: TextStyle(fontSize: 12.5, color: Colors.black87, height: 1.4),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email Terdaftar',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _sedangMengirim ? null : _kirimTautanReset,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _sedangMengirim ? 'MENGIRIM TAUTAN...' : 'KIRIM TAUTAN RESET SANDI',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}