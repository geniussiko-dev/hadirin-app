import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  // Mengambil stream data user berdasarkan email yang sedang login
  static Stream<DocumentSnapshot> streamProfilUser() {
    final String email = FirebaseAuth.instance.currentUser?.email ?? '';
    return FirebaseFirestore.instance.collection('users').doc(email).snapshots();
  }

  // Membuat inisial 2 huruf otomatis dari nama lengkap (contoh: "GENIUS SIKO" -> "GS")
  static String buatInisial(String nama) {
    final bagian = nama.trim().split(RegExp(r'\s+'));
    if (bagian.isEmpty || bagian[0].isEmpty) return 'US';
    if (bagian.length == 1) {
      return bagian[0].substring(0, bagian[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return (bagian[0][0] + bagian[1][0]).toUpperCase();
  }
}