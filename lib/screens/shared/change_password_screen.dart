import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'forgot_password_screen.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final TextEditingController _passwordLamaController = TextEditingController();
  final TextEditingController _passwordBaruController = TextEditingController();
  final TextEditingController _konfirmasiController = TextEditingController();
  bool _obscureLama = true;
  bool _obscureBaru = true;
  bool _obscureKonfirmasi = true;
  bool _sedangProses = false;

  Future<void> _ubahKataSandi() async {
    final String passLama = _passwordLamaController.text.trim();
    final String passBaru = _passwordBaruController.text.trim();
    final String konfirmasi = _konfirmasiController.text.trim();

    if (passLama.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan kata sandi lama Anda!'), backgroundColor: Colors.red),
      );
      return;
    }

    if (passBaru.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi baru minimal 6 karakter!'), backgroundColor: Colors.red),
      );
      return;
    }

    if (passBaru != konfirmasi) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Konfirmasi kata sandi baru tidak cocok!'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _sedangProses = true);
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      final String email = user?.email ?? '';

      // Verifikasi ulang dengan kata sandi lama sebelum mengganti sandi
      final AuthCredential credential = EmailAuthProvider.credential(
        email: email,
        password: passLama,
      );
      await user?.reauthenticateWithCredential(credential);
      await user?.updatePassword(passBaru);

      _passwordLamaController.clear();
      _passwordBaruController.clear();
      _konfirmasiController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kata sandi berhasil diperbarui!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      String pesan = 'Gagal mengubah kata sandi.';
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        pesan = 'Kata sandi lama yang Anda masukkan salah!';
      } else if (e.code == 'weak-password') {
        pesan = 'Kata sandi baru terlalu lemah.';
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesan), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangProses = false);
    }
  }

  @override
  void dispose() {
    _passwordLamaController.dispose();
    _passwordBaruController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String email = FirebaseAuth.instance.currentUser?.email ?? '-';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        title: const Text('Ubah Kata Sandi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(20),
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
                  Icon(Icons.lock_reset_rounded, color: Color(0xFF1E3A8A), size: 26),
                  SizedBox(width: 10),
                  Text('Keamanan Akun', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 6),
              Text('Akun aktif: $email', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 20),

              // Kata Sandi Lama
              TextField(
                controller: _passwordLamaController,
                obscureText: _obscureLama,
                decoration: InputDecoration(
                  labelText: 'Kata Sandi Lama',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureLama ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscureLama = !_obscureLama),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ForgotPasswordScreen(emailAwal: email)),
                  ),
                  child: const Text(
                    'Lupa kata sandi lama?',
                    style: TextStyle(fontSize: 12, color: Color(0xFF1E3A8A), fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // Kata Sandi Baru
              TextField(
                controller: _passwordBaruController,
                obscureText: _obscureBaru,
                decoration: InputDecoration(
                  labelText: 'Kata Sandi Baru (Min. 6 karakter)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureBaru ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscureBaru = !_obscureBaru),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Konfirmasi Kata Sandi Baru
              TextField(
                controller: _konfirmasiController,
                obscureText: _obscureKonfirmasi,
                decoration: InputDecoration(
                  labelText: 'Ulangi Kata Sandi Baru',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureKonfirmasi ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscureKonfirmasi = !_obscureKonfirmasi),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _sedangProses ? null : _ubahKataSandi,
                  child: _sedangProses
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('SIMPAN KATA SANDI BARU', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}