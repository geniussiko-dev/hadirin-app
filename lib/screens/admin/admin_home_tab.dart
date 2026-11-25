import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class AdminHomeTab extends StatefulWidget {
  const AdminHomeTab({super.key});

  @override
  State<AdminHomeTab> createState() => _AdminHomeTabState();
}

class _AdminHomeTabState extends State<AdminHomeTab> {
  final TextEditingController _latController = TextEditingController(text: '1.2665');
  final TextEditingController _lngController = TextEditingController(text: '124.8825');
  final TextEditingController _radiusController = TextEditingController(text: '100');
  bool _wajibDalamRadius = false;
  bool _sedangAmbilGps = false;

  @override
  void initState() {
    super.initState();
    _muatKonfigurasiGps();
  }

  Future<void> _muatKonfigurasiGps() async {
    final doc = await FirebaseFirestore.instance
        .collection('pengaturan_kampus')
        .doc('config')
        .get();
    if (doc.exists && doc.data() != null && mounted) {
      final d = doc.data()!;
      setState(() {
        _latController.text = (d['latitude'] ?? 1.2665).toString();
        _lngController.text = (d['longitude'] ?? 124.8825).toString();
        _radiusController.text = (d['radius_meter'] ?? 100).toString();
        _wajibDalamRadius = d['wajib_dalam_radius'] ?? false;
      });
    }
  }

  Future<void> _ambilTitikGpsSaatIni() async {
    setState(() => _sedangAmbilGps = true);
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _latController.text = pos.latitude.toStringAsFixed(6);
          _lngController.text = pos.longitude.toStringAsFixed(6);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil GPS: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangAmbilGps = false);
    }
  }

  Future<void> _simpanKonfigurasiGps() async {
    final double lat = double.tryParse(_latController.text.trim()) ?? 1.2665;
    final double lng = double.tryParse(_lngController.text.trim()) ?? 124.8825;
    final double radius = double.tryParse(_radiusController.text.trim()) ?? 100;

    await FirebaseFirestore.instance.collection('pengaturan_kampus').doc('config').set({
      'latitude': lat,
      'longitude': lng,
      'radius_meter': radius,
      'wajib_dalam_radius': _wajibDalamRadius,
      'diperbarui_pada': FieldValue.serverTimestamp(),
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Konfigurasi Geofencing Kampus berhasil disimpan!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Statistik Ringkas Sistem
          Row(
            children: [
              Expanded(child: _buildCounterCard('Pengguna', 'users', Icons.people, const Color(0xFF1E3A8A))),
              const SizedBox(width: 10),
              Expanded(child: _buildCounterCard('Mata Kuliah', 'mata_kuliah', Icons.menu_book, Colors.indigo)),
              const SizedBox(width: 10),
              Expanded(child: _buildCounterCard('Presensi', 'presensi', Icons.verified_user, Colors.green.shade700)),
            ],
          ),
          const SizedBox(height: 20),

          // Kartu Pengaturan Radius GPS Dinamis (Geofencing)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.location_searching_rounded, color: Color(0xFF1E3A8A)),
                        SizedBox(width: 8),
                        Text('Geofencing Radius Kampus', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: _sedangAmbilGps ? null : _ambilTitikGpsSaatIni,
                      icon: const Icon(Icons.my_location, size: 16),
                      label: Text(_sedangAmbilGps ? 'Mencari...' : 'Titik Saya', style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _latController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                        decoration: const InputDecoration(
                          labelText: 'Latitude Pusat',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _lngController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                        decoration: const InputDecoration(
                          labelText: 'Longitude Pusat',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _radiusController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Radius Toleransi (Meter)',
                    hintText: 'Contoh: 100',
                    suffixText: 'meter',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mode Ketat Geofencing', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: const Text(
                    'Tolak presensi mahasiswa jika berada di luar radius kampus',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _wajibDalamRadius,
                  activeColor: const Color(0xFF1E3A8A),
                  onChanged: (val) => setState(() => _wajibDalamRadius = val),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _simpanKonfigurasiGps,
                    icon: const Icon(Icons.save_rounded, size: 18),
                    label: const Text('SIMPAN PENGATURAN GPS'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCounterCard(String label, String collection, IconData icon, Color color) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snapshot) {
        final total = snapshot.data?.docs.length ?? 0;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text('$total', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        );
      },
    );
  }
}