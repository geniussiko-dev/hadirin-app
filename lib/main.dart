import 'package:flutter/material.dart';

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
        // Menggunakan warna Primary Navy Blue sesuai design.md
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A8A)),
        useMaterial3: true,
      ),
      // Scaffold sederhana sebagai layar sementara sebelum kita buat Layar Login
      home: const Scaffold(
        body: Center(
          child: Text(
            'Hello HadirIn',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}