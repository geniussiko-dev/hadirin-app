import 'package:flutter/material.dart';
import 'student_dashboard.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Off-white background
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon/Logo Placeholder
                const Icon(
                  Icons.how_to_reg, 
                  size: 80, 
                  color: Color(0xFF1E3A8A)
                ),
                const SizedBox(height: 16),
                
                // Teks Judul
                const Text(
                  'HadirIn',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Smart Presensi Geolocation',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 60),

                // Form Input: Email
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'EMAIL',
                    labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                    prefixIcon: Icon(Icons.email_outlined, color: Colors.grey),
                    border: UnderlineInputBorder(),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.grey),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1E3A8A), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Form Input: Password
                TextFormField(
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'PASSWORD',
                    labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                    prefixIcon: Icon(Icons.lock_outline, color: Colors.grey),
                    suffixIcon: Icon(Icons.visibility_off, color: Colors.grey),
                    border: UnderlineInputBorder(),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.grey),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF1E3A8A), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 48),

                // Tombol Login (Pill-shaped)
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: () {
                      // Navigasi ke Layar Beranda Mahasiswa
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const StudentDashboard()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30), // Pinggiran melingkar
                      ),
                      elevation: 5,
                      shadowColor: const Color(0xFF1E3A8A).withOpacity(0.5),
                    ),
                    child: const Text(
                      'SIGN IN',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Link Lupa Password
                TextButton(
                  onPressed: () {},
                  child: const Text(
                    'FORGOT PASSWORD?',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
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