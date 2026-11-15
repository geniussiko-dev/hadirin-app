import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'mahasiswa/student_dashboard.dart'; 
import 'dosen/lecturer_dashboard.dart';
import 'admin/admin_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isObscure = true; // Fitur: Status mata password (sembunyi/lihat)

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final emailInput = _emailController.text.trim();
    final passwordInput = _passwordController.text.trim();

    if (emailInput.isEmpty || passwordInput.isEmpty) {
      _tampilkanPesan('Email dan Kata Sandi tidak boleh kosong!');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailInput,
        password: passwordInput,
      );

      if (!mounted) return;
      
      final emailLower = emailInput.toLowerCase();
      if (emailLower.contains('admin')) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AdminDashboard()));
      } else if (emailLower.contains('dosen')) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LecturerDashboard()));
      } else {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const StudentDashboard()));
      }

    } on FirebaseAuthException catch (e) {
      String pesanError = 'Terjadi kesalahan sistem.';
      if (e.code == 'user-not-found' || e.code == 'invalid-email') {
        pesanError = 'Akun tidak ditemukan. Periksa kembali email Anda.';
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        pesanError = 'Kata sandi salah!';
      }
      _tampilkanPesan(pesanError);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan), backgroundColor: Colors.red.shade600, behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.how_to_reg, size: 80, color: Color(0xFF1E3A8A)),
                const SizedBox(height: 16),
                const Text('HadirIn', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A), letterSpacing: 1.5)),
                const SizedBox(height: 8),
                const Text('Sistem Presensi Pintar', style: TextStyle(fontSize: 14, color: Colors.grey)),
                const SizedBox(height: 60),

                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'ALAMAT EMAIL',
                    labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                    prefixIcon: Icon(Icons.email_outlined, color: Colors.grey),
                    border: UnderlineInputBorder(),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF1E3A8A), width: 2)),
                  ),
                ),
                const SizedBox(height: 24),

                TextFormField(
                  controller: _passwordController,
                  obscureText: _isObscure, // Terhubung dengan state mata
                  decoration: InputDecoration(
                    labelText: 'KATA SANDI',
                    labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                    prefixIcon: const Icon(Icons.lock_outline, color: Colors.grey),
                    // Fitur: Tombol Mata interaktif
                    suffixIcon: IconButton(
                      icon: Icon(_isObscure ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                      onPressed: () {
                        setState(() {
                          _isObscure = !_isObscure; // Balikkan status
                        });
                      },
                    ),
                    border: const UnderlineInputBorder(),
                    focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF1E3A8A), width: 2)),
                  ),
                ),
                const SizedBox(height: 48),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: _isLoading
                        ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('MASUK', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}