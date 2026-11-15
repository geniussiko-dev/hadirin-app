import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // File hasil generate dari Langkah 2
import 'screens/login_screen.dart'; // Sesuaikan path ini jika berbeda

void main() async {
  // 1. Wajib ditambahkan agar Flutter siap sebelum Firebase berjalan
  WidgetsFlutterBinding.ensureInitialized(); 
  
  // 2. Inisialisasi Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HadirIn',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF1E3A8A),
      ),
      home: const LoginScreen(), 
    );
  }
}