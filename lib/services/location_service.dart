import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HasilLokasi {
  final bool valid;
  final String pesan;
  final double latitude;
  final double longitude;
  final double jarakMeter;

  HasilLokasi({
    required this.valid,
    required this.pesan,
    required this.latitude,
    required this.longitude,
    required this.jarakMeter,
  });
}

class LocationService {
  // Koordinat default Fakultas Teknik UNIMA Tondano (fallback jika pengaturan Firestore belum diisi)
  static const double _defaultLat = 1.267345;
  static const double _defaultLng = 124.883210;
  static const double _defaultRadiusMeter = 150.0;

  static Future<HasilLokasi> cekLokasiKampus({bool isDaring = false}) async {
    // Jika kelas Daring, lewati validasi radius lokasi kampus
    if (isDaring) {
      return HasilLokasi(
        valid: true,
        pesan: 'Kelas Daring (Lokasi Disesuaikan)',
        latitude: 0.0,
        longitude: 0.0,
        jarakMeter: 0.0,
      );
    }

    try {
      // 1. Cek apakah layanan GPS / Lokasi aktif
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return HasilLokasi(
          valid: false,
          pesan: 'Layanan GPS/Lokasi tidak aktif. Aktifkan lokasi terlebih dahulu!',
          latitude: 0.0,
          longitude: 0.0,
          jarakMeter: 0.0,
        );
      }

      // 2. Cek & minta izin akses lokasi browser/perangkat
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return HasilLokasi(
            valid: false,
            pesan: 'Izin lokasi ditolak. Izinkan akses lokasi di pengaturan browser/HP!',
            latitude: 0.0,
            longitude: 0.0,
            jarakMeter: 0.0,
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return HasilLokasi(
          valid: false,
          pesan: 'Izin lokasi diblokir permanen. Buka pengaturan situs browser untuk mengizinkan lokasi.',
          latitude: 0.0,
          longitude: 0.0,
          jarakMeter: 0.0,
        );
      }

      // 3. Ambil posisi saat ini dengan batas waktu 12 detik agar tidak menggantung di Web/iOS
      final Position posisi = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: kIsWeb ? LocationAccuracy.medium : LocationAccuracy.high,
          timeLimit: const Duration(seconds: 12),
        ),
      );

      // 4. Ambil titik pusat & radius kampus dinamis dari Firestore (jika tersedia)
      double targetLat = _defaultLat;
      double targetLng = _defaultLng;
      double radiusMaksimal = _defaultRadiusMeter;

      try {
        final docLokasi = await FirebaseFirestore.instance
            .collection('pengaturan')
            .doc('lokasi_kampus')
            .get()
            .timeout(const Duration(seconds: 5));

        if (docLokasi.exists && docLokasi.data() != null) {
          final data = docLokasi.data()!;
          targetLat = (data['latitude'] as num?)?.toDouble() ?? _defaultLat;
          targetLng = (data['longitude'] as num?)?.toDouble() ?? _defaultLng;
          radiusMaksimal = (data['radius_meter'] as num?)?.toDouble() ?? _defaultRadiusMeter;
        }
      } catch (_) {
        // Gunakan koordinat default jika dokumen pengaturan belum dibuat atau jaringan lambat
      }

      // 5. Hitung jarak mahasiswa ke titik kampus (meter)
      final double jarak = Geolocator.distanceBetween(
        posisi.latitude,
        posisi.longitude,
        targetLat,
        targetLng,
      );

      if (jarak <= radiusMaksimal) {
        return HasilLokasi(
          valid: true,
          pesan: 'Dalam area kampus (${jarak.round()} m dari titik pusat)',
          latitude: posisi.latitude,
          longitude: posisi.longitude,
          jarakMeter: jarak,
        );
      } else {
        return HasilLokasi(
          valid: false,
          pesan: 'Di luar area kampus! Jarak Anda ${jarak.round()} m (Maks. ${radiusMaksimal.round()} m).',
          latitude: posisi.latitude,
          longitude: posisi.longitude,
          jarakMeter: jarak,
        );
      }
    } on TimeoutException {
      return HasilLokasi(
        valid: false,
        pesan: 'Waktu pencarian GPS habis (Timeout). Pastikan sinyal stabil dan izin lokasi browser aktif.',
        latitude: 0.0,
        longitude: 0.0,
        jarakMeter: 0.0,
      );
    } catch (e) {
      return HasilLokasi(
        valid: false,
        pesan: 'Gagal mendeteksi lokasi: $e',
        latitude: 0.0,
        longitude: 0.0,
        jarakMeter: 0.0,
      );
    }
  }
}