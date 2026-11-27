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
  // Koordinat default Fakultas Teknik UNIMA Tondano (fallback jika belum diisi)
  static const double defaultLat = 1.267345;
  static const double defaultLng = 124.883210;
  static const double defaultRadiusMeter = 100.0;

  /// Mengambil koordinat GPS terkini untuk Dosen saat membuka sesi kelas
  static Future<HasilLokasi> ambilLokasiDosen() async {
    try {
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

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return HasilLokasi(
            valid: false,
            pesan: 'Izin lokasi ditolak. Izinkan akses lokasi di browser/HP!',
            latitude: 0.0,
            longitude: 0.0,
            jarakMeter: 0.0,
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return HasilLokasi(
          valid: false,
          pesan: 'Izin lokasi diblokir permanen. Buka pengaturan situs browser untuk mengizinkan.',
          latitude: 0.0,
          longitude: 0.0,
          jarakMeter: 0.0,
        );
      }

      final Position posisi = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: kIsWeb ? LocationAccuracy.medium : LocationAccuracy.high,
          timeLimit: const Duration(seconds: 12),
        ),
      );

      return HasilLokasi(
        valid: true,
        pesan: 'Titik lokasi kelas berhasil diambil',
        latitude: posisi.latitude,
        longitude: posisi.longitude,
        jarakMeter: 0.0,
      );
    } on TimeoutException {
      return HasilLokasi(
        valid: false,
        pesan: 'Waktu pencarian GPS habis (Timeout). Coba lagi di area sinyal lebih baik.',
        latitude: 0.0,
        longitude: 0.0,
        jarakMeter: 0.0,
      );
    } catch (e) {
      return HasilLokasi(
        valid: false,
        pesan: 'Gagal mengambil lokasi: $e',
        latitude: 0.0,
        longitude: 0.0,
        jarakMeter: 0.0,
      );
    }
  }

  /// Validasi lokasi mahasiswa terhadap koordinat sesi yang dibuka Dosen
  static Future<HasilLokasi> cekLokasiKampus({
    bool isDaring = false,
    double? targetLat,
    double? targetLng,
    double? radiusMeter,
    bool modeKetat = true,
  }) async {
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

      final Position posisi = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: kIsWeb ? LocationAccuracy.medium : LocationAccuracy.high,
          timeLimit: const Duration(seconds: 12),
        ),
      );

      // Gunakan koordinat sesi dosen jika tersedia; jika belum, fallback ke pengaturan global/default
      double latPusat = targetLat ?? defaultLat;
      double lngPusat = targetLng ?? defaultLng;
      double radiusMaksimal = radiusMeter ?? defaultRadiusMeter;
      bool wajibDalamRadius = modeKetat;

      if (targetLat == null || targetLng == null) {
        try {
          final docLokasi = await FirebaseFirestore.instance
              .collection('pengaturan')
              .doc('lokasi_kampus')
              .get()
              .timeout(const Duration(seconds: 5));

          if (docLokasi.exists && docLokasi.data() != null) {
            final data = docLokasi.data()!;
            latPusat = (data['latitude'] as num?)?.toDouble() ?? defaultLat;
            lngPusat = (data['longitude'] as num?)?.toDouble() ?? defaultLng;
            radiusMaksimal = (data['radius_meter'] as num?)?.toDouble() ?? defaultRadiusMeter;
            wajibDalamRadius = (data['mode_ketat'] as bool?) ?? true;
          }
        } catch (_) {}
      }

      final double jarak = Geolocator.distanceBetween(
        posisi.latitude,
        posisi.longitude,
        latPusat,
        lngPusat,
      );

      if (jarak <= radiusMaksimal) {
        return HasilLokasi(
          valid: true,
          pesan: 'Dalam radius kelas (${jarak.round()} m dari titik dosen)',
          latitude: posisi.latitude,
          longitude: posisi.longitude,
          jarakMeter: jarak,
        );
      } else {
        if (wajibDalamRadius) {
          return HasilLokasi(
            valid: false,
            pesan: 'Di luar radius kelas! Jarak Anda ${jarak.round()} m (Maks. ${radiusMaksimal.round()} m).',
            latitude: posisi.latitude,
            longitude: posisi.longitude,
            jarakMeter: jarak,
          );
        } else {
          return HasilLokasi(
            valid: true,
            pesan: 'Luar radius (${jarak.round()} m • Mode Ketat Nonaktif)',
            latitude: posisi.latitude,
            longitude: posisi.longitude,
            jarakMeter: jarak,
          );
        }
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