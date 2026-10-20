import 'package:flutter/material.dart';
import 'screens/login_screen.dart'; // Memanggil file login screen

void main() {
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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A8A)),
        useMaterial3: true,
      ),
      // Jadikan LoginScreen sebagai halaman utama
      home: const LoginScreen(), 
    );
  }
}