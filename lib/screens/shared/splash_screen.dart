import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../login_screen.dart';
import '../admin/admin_dashboard.dart';
import '../dosen/lecturer_dashboard.dart';
import '../mahasiswa/student_dashboard.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _radarController;
  late AnimationController _scanController;
  late AnimationController _introController;

  late Animation<double> _logoScale;
  late Animation<double> _textFade;
  late Animation<Offset> _textSlide;

  @override
  void initState() {
    super.initState();

    // 1. Animasi gelombang radar GPS (looping terus-menerus)
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    // 2. Animasi garis laser pemindai sidik jari naik-turun
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    // 3. Animasi kemunculan logo & tipografi
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _logoScale = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOutBack,
    );

    _textFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
    );

    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic),
    ));

    _introController.forward();
    _navigasiSetelahIntro();
  }

  Future<void> _navigasiSetelahIntro() async {
    // Beri waktu 2.8 detik agar motion graphic tampil utuh
    await Future.delayed(const Duration(milliseconds: 2800));
    if (!mounted) return;

    final user = FirebaseAuth.instance.currentUser;
    Widget tujuan = const LoginScreen();

    // Jika user sebelumnya belum logout, langsung arahkan ke dashboardnya
    if (user != null && user.email != null) {
      final email = user.email!.toLowerCase();
      try {
        final docUser = await FirebaseFirestore.instance.collection('users').doc(email).get();
        final roleFirestore = docUser.data()?['role'] ?? '';

        if (email.contains('admin') || roleFirestore == 'Admin') {
          tujuan = const AdminDashboard();
        } else if (roleFirestore == 'Dosen' || email.contains('dosen')) {
          tujuan = const LecturerDashboard();
        } else {
          tujuan = const StudentDashboard();
        }
      } catch (_) {
        tujuan = const LoginScreen();
      }
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (_, __, ___) => tujuan,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _radarController.dispose();
    _scanController.dispose();
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F172A), // Slate Deep Navy
              Color(0xFF1E3A8A), // Royal Blue
              Color(0xFF1D4ED8), // Vibrant Tech Blue
            ],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Ornamen lingkaran cahaya lembut di sudut latar
            Positioned(
              top: -80,
              right: -60,
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.blueAccent.withOpacity(0.15),
                ),
              ),
            ),
            Positioned(
              bottom: -100,
              left: -80,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.cyanAccent.withOpacity(0.08),
                ),
              ),
            ),

            // Konten Utama Motion Graphic
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 220,
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Layer 1: Gelombang Radar GPS
                      AnimatedBuilder(
                        animation: _radarController,
                        builder: (context, child) {
                          return CustomPaint(
                            size: const Size(220, 220),
                            painter: _RadarPulsePainter(_radarController.value),
                          );
                        },
                      ),

                      // Layer 2: Inti Ikon Sidik Jari + Laser Scanner
                      ScaleTransition(
                        scale: _logoScale,
                        child: Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.25),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Icon(
                                  Icons.fingerprint_rounded,
                                  size: 62,
                                  color: Colors.white,
                                ),
                                // Garis Laser Pemindai Biometrik
                                AnimatedBuilder(
                                  animation: _scanController,
                                  builder: (context, _) {
                                    final double offsetY = -34 + (_scanController.value * 68);
                                    return Transform.translate(
                                      offset: Offset(0, offsetY),
                                      child: Container(
                                        width: 84,
                                        height: 3,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF38BDF8),
                                          borderRadius: BorderRadius.circular(4),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Color(0xFF38BDF8),
                                              blurRadius: 10,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Layer 3: Tipografi Brand Reveal
                FadeTransition(
                  opacity: _textFade,
                  child: SlideTransition(
                    position: _textSlide,
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Hadir',
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.8,
                              ),
                            ),
                            Text(
                              'In',
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                color: Colors.lightBlueAccent.shade100,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withOpacity(0.18)),
                          ),
                          child: const Text(
                            'SMART BIOMETRIC & GPS ATTENDANCE',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white70,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Footer Kampus di Bawah
            Positioned(
              bottom: 32,
              child: FadeTransition(
                opacity: _textFade,
                child: const Text(
                  'PTIK • Universitas Negeri Manado',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// CustomPainter untuk menggambar 2 cincin radar GPS yang berdenyut keluar
class _RadarPulsePainter extends CustomPainter {
  final double progress;
  _RadarPulsePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double maxRadius = size.width / 2;

    for (int i = 0; i < 2; i++) {
      final double waveProgress = (progress + (i * 0.5)) % 1.0;
      final double radius = 48 + (waveProgress * (maxRadius - 48));
      final double opacity = (1.0 - waveProgress).clamp(0.0, 1.0) * 0.45;

      final Paint paint = Paint()
        ..color = const Color(0xFF38BDF8).withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPulsePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}