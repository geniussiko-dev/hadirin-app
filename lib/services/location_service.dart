import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HasilLokasi {
  final bool valid;
  final double latitude;
  final double longitude;
  final double jarakMeter;
  final String pesan;

  HasilLokasi({
    required this.valid,
    required this.latitude,
    required this.longitude,
    required this.jarakMeter,
    required this.pesan,
  });
}

class LocationService {
  static const double defaultLat = 1.2665;
  static const double defaultLng = 124.8825;
  static const double defaultRadiusMeter = 100.0;

  static Future<void> inisialisasiIzinLokasi() async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
    } catch (_) {}
  }

  static Future<HasilLokasi> cekLokasiKampus({bool isDaring = false}) async {
    try {
      double targetLat = defaultLat;
      double targetLng = defaultLng;
      double maxRadius = defaultRadiusMeter;
      bool wajibDalamRadius = false;

      final configDoc = await FirebaseFirestore.instance
          .collection('pengaturan_kampus')
          .doc('config')
          .get();

      if (configDoc.exists && configDoc.data() != null) {
        final data = configDoc.data()!;
        targetLat = (data['latitude'] ?? defaultLat).toDouble();
        targetLng = (data['longitude'] ?? defaultLng).toDouble();
        maxRadius = (data['radius_meter'] ?? defaultRadiusMeter).toDouble();
        wajibDalamRadius = data['wajib_dalam_radius'] ?? false;
      }

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return HasilLokasi(
          valid: false,
          latitude: 0,
          longitude: 0,
          jarakMeter: 0,
          pesan: 'GPS HP tidak aktif. Nyalakan Lokasi terlebih dahulu!',
        );
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return HasilLokasi(
            valid: false,
            latitude: 0,
            longitude: 0,
            jarakMeter: 0,
            pesan: 'Izin lokasi ditolak oleh pengguna.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return HasilLokasi(
          valid: false,
          latitude: 0,
          longitude: 0,
          jarakMeter: 0,
          pesan: 'Izin lokasi diblokir permanen di pengaturan HP.',
        );
      }

      Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      double jarak = Geolocator.distanceBetween(
        pos.latitude,
        pos.longitude,
        targetLat,
        targetLng,
      );

      if (isDaring) {
        return HasilLokasi(
          valid: true,
          latitude: pos.latitude,
          longitude: pos.longitude,
          jarakMeter: jarak,
          pesan: 'Kelas Daring • Lokasi Tercatat (${jarak.round()}m dari kampus)',
        );
      }

      if (wajibDalamRadius && jarak > maxRadius) {
        return HasilLokasi(
          valid: false,
          latitude: pos.latitude,
          longitude: pos.longitude,
          jarakMeter: jarak,
          pesan: 'Di luar area kampus (${jarak.round()}m dari titik pusat, maksimal ${maxRadius.round()}m).',
        );
      }

      return HasilLokasi(
        valid: true,
        latitude: pos.latitude,
        longitude: pos.longitude,
        jarakMeter: jarak,
        pesan: jarak <= maxRadius
            ? 'Dalam Area Kampus (${jarak.round()}m)'
            : 'Tercatat GPS (${jarak.round()}m dari titik pusat)',
      );
    } catch (e) {
      return HasilLokasi(
        valid: false,
        latitude: 0,
        longitude: 0,
        jarakMeter: 0,
        pesan: 'Gagal membaca GPS: $e',
      );
    }
  }
}