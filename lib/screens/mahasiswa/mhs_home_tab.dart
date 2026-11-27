import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:local_auth/local_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/user_service.dart';
import '../../services/location_service.dart';
import '../../services/device_service.dart';

class MhsHomeTab extends StatefulWidget {
  const MhsHomeTab({super.key});

  @override
  State<MhsHomeTab> createState() => _MhsHomeTabState();
}

class _MhsHomeTabState extends State<MhsHomeTab> {
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  final LocalAuthentication _auth = LocalAuthentication();
  bool _sedangProsesAbsen = false;

  Future<void> _mintaTokenDanAbsen({
    required String kodeSesi,
    required String mataKuliah,
    required int pertemuanKe,
    required String jenisPertemuan,
    required bool isDaring,
    required String tokenAsli,
    double? targetLat,
    double? targetLng,
    double? radiusMeter,
    bool modeKetat = true,
  }) async {
    if (_sedangProsesAbsen) return;

    final TextEditingController tokenController = TextEditingController();
    String? pesanErrorDialog;

    final bool? tokenValid = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.vpn_key_rounded, color: Color(0xFF1E3A8A)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Verifikasi Token Kelas',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masukkan 6 digit kode token dari Dosen untuk $mataKuliah (Pertemuan $pertemuanKe).',
                style: const TextStyle(fontSize: 12.5, color: Colors.black87, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: tokenController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 6,
                ),
                decoration: InputDecoration(
                  labelText: 'Kode Token (6 Digit)',
                  counterText: '',
                  errorText: pesanErrorDialog,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final String input = tokenController.text.trim();
                if (input.isEmpty) {
                  setDialogState(() => pesanErrorDialog = 'Masukkan kode token dari Dosen!');
                  return;
                }
                if (tokenAsli.isNotEmpty && input != tokenAsli) {
                  setDialogState(() => pesanErrorDialog = 'Token salah! Pastikan Anda berada di kelas.');
                  return;
                }
                Navigator.pop(context, true);
              },
              child: const Text('Lanjut Verifikasi'),
            ),
          ],
        ),
      ),
    );

    if (tokenValid == true && mounted) {
      await _absenDenganSidikJari(
        kodeSesi: kodeSesi,
        mataKuliah: mataKuliah,
        pertemuanKe: pertemuanKe,
        jenisPertemuan: jenisPertemuan,
        isDaring: isDaring,
        tokenTerverifikasi: tokenController.text.trim(),
        targetLat: targetLat,
        targetLng: targetLng,
        radiusMeter: radiusMeter,
        modeKetat: modeKetat,
      );
    }
  }

  Future<void> _absenDenganSidikJari({
    required String kodeSesi,
    required String mataKuliah,
    required int pertemuanKe,
    required String jenisPertemuan,
    required bool isDaring,
    required String tokenTerverifikasi,
    double? targetLat,
    double? targetLng,
    double? radiusMeter,
    bool modeKetat = true,
  }) async {
    if (_sedangProsesAbsen) return;
    setState(() => _sedangProsesAbsen = true);

    try {
      final String emailMahasiswa = _currentUser?.email ?? 'mahasiswa@unima.ac.id';
      final String uidMahasiswa = _currentUser?.uid ?? '';

      // 1a. Cek duplikat kehadiran pada sesi yang sama
      final cekDuplikat = await FirebaseFirestore.instance
          .collection('presensi')
          .where('kode_sesi', isEqualTo: kodeSesi)
          .where('email_mahasiswa', isEqualTo: emailMahasiswa)
          .get();

      if (cekDuplikat.docs.isNotEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Anda sudah tercatat hadir pada sesi ini!'), backgroundColor: Colors.orange),
        );
        return;
      }

      // 1b. Cek apakah sudah mengajukan izin/sakit pada sesi yang sama
      final cekIzinSesi = await FirebaseFirestore.instance
          .collection('pengajuan_izin')
          .where('email_mahasiswa', isEqualTo: emailMahasiswa)
          .where('kode_sesi', isEqualTo: kodeSesi)
          .get();

      final bool sudahIzinSesiIni = cekIzinSesi.docs.any((d) {
        final st = (d.data()['status_persetujuan'] ?? 'Menunggu').toString();
        return st != 'Ditolak';
      });

      if (sudahIzinSesiIni) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Anda sudah mengajukan Izin/Sakit untuk sesi pertemuan ini!'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Ambil Hardware Fingerprint / ID Perangkat
      final String deviceId = await DeviceService.getUniqueDeviceId();

      // 1c. Account-to-Device Binding (1 Akun Mahasiswa Terikat pada 1 Perangkat Tetap)
      bool perluSimpanDeviceBaru = false;
      if (uidMahasiswa.isNotEmpty) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uidMahasiswa)
            .get();

        final String registeredDeviceId =
            (userDoc.data()?['registered_device_id'] ?? '').toString();

        if (registeredDeviceId.isNotEmpty && registeredDeviceId != deviceId) {
          if (!mounted) return;
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              title: const Row(
                children: [
                  Icon(Icons.devices_other_rounded, color: Colors.red, size: 28),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Perangkat Tidak Sesuai',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                  ),
                ],
              ),
              content: const Text(
                'Akun Anda sudah terikat pada perangkat lain yang digunakan saat presensi sebelumnya.\n\n'
                'Presensi melalui perangkat teman tidak diizinkan. Jika Anda baru saja mengganti HP atau browser utama, hubungi Dosen/Admin untuk reset perangkat.',
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Mengerti'),
                ),
              ],
            ),
          );
          return;
        }

        if (registeredDeviceId.isEmpty) {
          perluSimpanDeviceBaru = true;
        }
      }

      // 1d. Cek Anti-Titip Absen per Sesi (1 Perangkat = 1 Mahasiswa per sesi)
      final cekPerangkat = await FirebaseFirestore.instance
          .collection('presensi')
          .where('kode_sesi', isEqualTo: kodeSesi)
          .where('device_id', isEqualTo: deviceId)
          .get();

      if (cekPerangkat.docs.isNotEmpty) {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: const Row(
              children: [
                Icon(Icons.phonelink_lock, color: Colors.red, size: 28),
                SizedBox(width: 10),
                Expanded(child: Text('Deteksi Titip Absen', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
              ],
            ),
            content: const Text(
              'Perangkat ini sudah digunakan untuk presensi pada sesi ini.\n\n'
              'Satu perangkat hanya berlaku untuk satu akun mahasiswa per sesi.',
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(context),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
        return;
      }

      // 2. Verifikasi Lokasi GPS terhadap titik koordinat sesi Dosen
      final HasilLokasi lokasi = await LocationService.cekLokasiKampus(
        isDaring: isDaring,
        targetLat: targetLat,
        targetLng: targetLng,
        radiusMeter: radiusMeter,
        modeKetat: modeKetat,
      );
      if (!lokasi.valid) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lokasi.pesan), backgroundColor: Colors.red),
        );
        return;
      }

      // 3. Verifikasi Biometrik (APK Android) atau Hardware Fingerprint + GPS (Web/iOS Browser)
      bool terautentikasi = false;
      String metodeVerifikasi = '';

      if (kIsWeb) {
        terautentikasi = true;
        metodeVerifikasi = 'Token + Device Lock + GPS (Web)';
      } else {
        final bool perangkatDidukung = await _auth.isDeviceSupported();
        final List daftarBiometrik = await _auth.getAvailableBiometrics();
        final bool punyaSidikJari = daftarBiometrik.isNotEmpty;

        if (!perangkatDidukung) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Aktifkan kunci layar (Sidik Jari / PIN / Pola) di pengaturan HP Anda terlebih dahulu!'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        terautentikasi = await _auth.authenticate(
          localizedReason: punyaSidikJari
              ? 'Tempelkan sidik jari Anda untuk absen $mataKuliah'
              : 'Masukkan PIN / Pola layar HP Anda untuk absen $mataKuliah',
          biometricOnly: false,
          persistAcrossBackgrounding: true,
        );
        metodeVerifikasi = punyaSidikJari ? 'Token + Sidik Jari + GPS' : 'Token + PIN Layar + GPS';
      }

      // 4. Simpan ke Cloud Firestore & Ikat Perangkat ke Akun Mahasiswa
      if (terautentikasi) {
        final String modeKelas = isDaring ? 'Daring' : 'Luring';

        await FirebaseFirestore.instance.collection('presensi').add({
          'kode_sesi': kodeSesi,
          'mata_kuliah': mataKuliah,
          'pertemuan_ke': pertemuanKe,
          'jenis_pertemuan': jenisPertemuan,
          'mode_kelas': modeKelas,
          'token_digunakan': tokenTerverifikasi,
          'email_mahasiswa': emailMahasiswa,
          'device_id': deviceId,
          'waktu_absen': FieldValue.serverTimestamp(),
          'metode': metodeVerifikasi,
          'status': 'Hadir',
          'latitude': lokasi.latitude,
          'longitude': lokasi.longitude,
          'jarak_meter': lokasi.jarakMeter.round(),
          'keterangan_lokasi': lokasi.pesan,
        });

        // Daftarkan perangkat ini secara permanen ke akun mahasiswa pada presensi pertama
        if (perluSimpanDeviceBaru && uidMahasiswa.isNotEmpty) {
          await FirebaseFirestore.instance.collection('users').doc(uidMahasiswa).set({
            'registered_device_id': deviceId,
            'registered_device_platform': kIsWeb ? 'web' : 'android',
            'registered_device_updated_at': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        if (!mounted) return;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: const Row(
              children: [
                Icon(Icons.verified_user, color: Colors.green, size: 30),
                SizedBox(width: 10),
                Text('Presensi Berhasil!', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ],
            ),
            content: Text(
              'Mata Kuliah: $mataKuliah ($modeKelas)\n'
              'Sesi: Pertemuan ke-$pertemuanKe ($jenisPertemuan)\n'
              'Metode: $metodeVerifikasi\n'
              'Status: Hadir\n'
              'Lokasi: ${lokasi.pesan}',
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Autentikasi dibatalkan atau gagal: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _sedangProsesAbsen = false);
    }
  }

  /// Dialog Pengajuan Izin / Sakit berbasis Sesi Aktif yang dibuka Dosen
  void _tampilkanDialogIzin({
    required List daftarSesiTersedia,
    String? kodeSesiAwal,
  }) {
    if (daftarSesiTersedia.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada sesi aktif yang tersedia untuk pengajuan izin.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    String kodeSesiDipilih = kodeSesiAwal ?? daftarSesiTersedia.first['kode_sesi'].toString();
    String jenisIzin = 'Izin';
    String modeBuktiSakit = 'galeri';
    final TextEditingController alasanController = TextEditingController();
    final TextEditingController tautanDokumenController = TextEditingController();
    final ImagePicker imagePicker = ImagePicker();
    String? buktiBase64;
    String namaFileBukti = '';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final Map sesiTerpilih = daftarSesiTersedia.firstWhere(
            (s) => s['kode_sesi'] == kodeSesiDipilih,
            orElse: () => daftarSesiTersedia.first,
          );

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Pengajuan Izin / Sakit', style: TextStyle(fontWeight: FontWeight.bold)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sesi Perkuliahan Aktif',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: kodeSesiDipilih,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: daftarSesiTersedia.map((sesi) {
                      final String kode = sesi['kode_sesi'].toString();
                      final String mk = sesi['mata_kuliah'].toString();
                      final int pert = sesi['pertemuan_ke'] ?? 1;
                      return DropdownMenuItem<String>(
                        value: kode,
                        child: Text(
                          '$mk (Pertemuan $pert)',
                          style: const TextStyle(fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => kodeSesiDipilih = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text('Keterangan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Izin'),
                        selected: jenisIzin == 'Izin',
                        onSelected: (_) => setDialogState(() {
                          jenisIzin = 'Izin';
                          buktiBase64 = null;
                          namaFileBukti = '';
                          tautanDokumenController.clear();
                        }),
                      ),
                      const SizedBox(width: 10),
                      ChoiceChip(
                        label: const Text('Sakit'),
                        selected: jenisIzin == 'Sakit',
                        onSelected: (_) => setDialogState(() => jenisIzin = 'Sakit'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: alasanController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Alasan Singkat',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  if (jenisIzin == 'Sakit') ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Lampiran Surat Keterangan Sakit',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.photo_library_outlined, size: 16),
                                SizedBox(width: 6),
                                Text('Foto Galeri', style: TextStyle(fontSize: 12)),
                              ],
                            ),
                            selected: modeBuktiSakit == 'galeri',
                            onSelected: (_) => setDialogState(() {
                              modeBuktiSakit = 'galeri';
                              tautanDokumenController.clear();
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.link_rounded, size: 16),
                                SizedBox(width: 6),
                                Text('Link PDF/Word', style: TextStyle(fontSize: 12)),
                              ],
                            ),
                            selected: modeBuktiSakit == 'tautan',
                            onSelected: (_) => setDialogState(() {
                              modeBuktiSakit = 'tautan';
                              buktiBase64 = null;
                              namaFileBukti = '';
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (modeBuktiSakit == 'galeri') ...[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final XFile? file = await imagePicker.pickImage(
                              source: ImageSource.gallery,
                              maxWidth: 800,
                              imageQuality: 65,
                            );
                            if (file != null) {
                              final Uint8List bytes = await file.readAsBytes();
                              if (bytes.lengthInBytes > 700 * 1024) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Ukuran gambar maksimal 700 KB!'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                                return;
                              }
                              setDialogState(() {
                                buktiBase64 = base64Encode(bytes);
                                namaFileBukti = file.name;
                              });
                            }
                          },
                          icon: const Icon(Icons.image_search_rounded, size: 18),
                          label: const Text('Pilih Foto Surat Dokter', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      if (buktiBase64 != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.memory(
                                  base64Decode(buktiBase64!),
                                  width: 42,
                                  height: 42,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  namaFileBukti.isNotEmpty ? namaFileBukti : 'Foto terlampir',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.green),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 18, color: Colors.red),
                                onPressed: () => setDialogState(() {
                                  buktiBase64 = null;
                                  namaFileBukti = '';
                                }),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ] else ...[
                      TextField(
                        controller: tautanDokumenController,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Tautan File PDF / Word (Google Drive)',
                          prefixIcon: Icon(Icons.description_outlined),
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white),
                onPressed: () async {
                  if (alasanController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Alasan wajib diisi!'), backgroundColor: Colors.red),
                    );
                    return;
                  }

                  final String linkDoc = tautanDokumenController.text.trim();
                  if (jenisIzin == 'Sakit') {
                    if (modeBuktiSakit == 'galeri' && buktiBase64 == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Lampirkan foto bukti sakit dari galeri!'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                    if (modeBuktiSakit == 'tautan' && linkDoc.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Masukkan tautan dokumen PDF/Word bukti sakit!'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                  }

                  await FirebaseFirestore.instance.collection('pengajuan_izin').add({
                    'kode_sesi': sesiTerpilih['kode_sesi'],
                    'mata_kuliah': sesiTerpilih['mata_kuliah'],
                    'pertemuan_ke': sesiTerpilih['pertemuan_ke'] ?? 1,
                    'jenis_pertemuan': sesiTerpilih['jenis_pertemuan'] ?? 'Perkuliahan',
                    'email_mahasiswa': _currentUser?.email ?? 'mahasiswa@unima.ac.id',
                    'jenis': jenisIzin,
                    'alasan': alasanController.text.trim(),
                    'bukti_foto_base64': modeBuktiSakit == 'galeri' ? buktiBase64 : null,
                    'tautan_dokumen': modeBuktiSakit == 'tautan' ? linkDoc : '',
                    'nama_file_bukti': modeBuktiSakit == 'galeri' ? namaFileBukti : linkDoc,
                    'tipe_file_bukti': jenisIzin == 'Sakit' ? modeBuktiSakit : '',
                    'status_persetujuan': 'Menunggu',
                    'waktu_pengajuan': FieldValue.serverTimestamp(),
                  });

                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pengajuan izin berhasil dikirim ke Dosen pengampu sesi!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
                child: const Text('Kirim Pengajuan'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String emailUser = _currentUser?.email ?? 'mahasiswa@unima.ac.id';

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('presensi')
          .where('email_mahasiswa', isEqualTo: emailUser)
          .snapshots(),
      builder: (context, presensiSnap) {
        final presensiDocs = presensiSnap.data?.docs ?? [];
        int totalHadir = 0;
        int totalIzinSakit = 0;
        final Set<String> sesiSudahAbsen = {};

        for (var d in presensiDocs) {
          final data = d.data() as Map<String, dynamic>;
          final status = (data['status'] ?? 'Hadir').toString();
          final kode = (data['kode_sesi'] ?? '').toString();
          if (kode.isNotEmpty) sesiSudahAbsen.add(kode);

          if (status == 'Hadir') {
            totalHadir++;
          } else {
            totalIzinSakit++;
          }
        }

        final int totalTercatat = totalHadir + totalIzinSakit;
        final int persenHadir = totalTercatat == 0 ? 100 : ((totalHadir / totalTercatat) * 100).round();

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('pengajuan_izin')
              .where('email_mahasiswa', isEqualTo: emailUser)
              .snapshots(),
          builder: (context, izinSnap) {
            final izinDocs = izinSnap.data?.docs ?? [];
            final Map<String, String> sesiSudahIzin = {};
            for (var doc in izinDocs) {
              final d = doc.data() as Map<String, dynamic>;
              final statusIzin = (d['status_persetujuan'] ?? 'Menunggu').toString();
              final kode = (d['kode_sesi'] ?? '').toString();
              final jenis = (d['jenis'] ?? 'Izin').toString();
              if (kode.isNotEmpty && statusIzin != 'Ditolak') {
                sesiSudahIzin[kode] = '$jenis ($statusIzin)';
              }
            }

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('sesi_aktif').where('status', isEqualTo: 'aktif').snapshots(),
              builder: (context, snapshot) {
                final sesiDocs = snapshot.data?.docs ?? [];

                final List daftarSesiBelumDiisi = [];
                for (var doc in sesiDocs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final String kodeSesi = (data['kode_sesi'] ?? doc.id).toString();
                  if (!sesiSudahAbsen.contains(kodeSesi) && !sesiSudahIzin.containsKey(kodeSesi)) {
                    daftarSesiBelumDiisi.add({
                      'kode_sesi': kodeSesi,
                      'mata_kuliah': data['mata_kuliah'] ?? 'Mata Kuliah',
                      'pertemuan_ke': data['pertemuan_ke'] ?? 1,
                      'jenis_pertemuan': data['jenis_pertemuan'] ?? 'Perkuliahan',
                    });
                  }
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Kartu Identitas Akademik
                      StreamBuilder<DocumentSnapshot>(
                        stream: UserService.streamProfilUser(),
                        builder: (context, userSnap) {
                          final uData = userSnap.data?.data() as Map<String, dynamic>?;
                          final String nim = uData?['nim'] ?? '-';
                          final String semester = uData?['semester'] ?? '-';

                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('NIM', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                    const SizedBox(height: 4),
                                    Text(nim, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Semester', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                    const SizedBox(height: 4),
                                    Text(semester, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text('Status', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                      decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                                      child: const Text('Aktif', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),

                      // 2. Kartu Ringkasan Kehadiran
                      Row(
                        children: [
                          Expanded(child: _buildMiniStat('Hadir', '$totalHadir', Colors.green)),
                          const SizedBox(width: 10),
                          Expanded(child: _buildMiniStat('Izin / Sakit', '$totalIzinSakit', Colors.orange)),
                          const SizedBox(width: 10),
                          Expanded(child: _buildMiniStat('Persentase', '$persenHadir%', const Color(0xFF1E3A8A))),
                        ],
                      ),
                      const SizedBox(height: 20),

                      const Text(
                        'Sesi Presensi Dibuka Dosen',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),

                      // 3. Daftar Sesi Aktif
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
                      else if (sesiDocs.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.fingerprint, size: 48, color: Colors.grey),
                              SizedBox(height: 10),
                              Text('Belum ada sesi presensi yang dibuka', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                              SizedBox(height: 4),
                              Text(
                                'Tunggu dosen membuka sesi mata kuliah di kelas sebelum absen atau mengajukan izin.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      else
                        Column(
                          children: sesiDocs.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final String kodeSesi = (data['kode_sesi'] ?? doc.id).toString();
                            final String matkul = data['mata_kuliah'] ?? 'Mata Kuliah';
                            final int pertemuanKe = data['pertemuan_ke'] ?? 1;
                            final String jenisPertemuan = data['jenis_pertemuan'] ?? 'Perkuliahan';
                            final String modeKelas = data['mode_kelas'] ?? 'Luring';
                            final String tokenAsli = (data['token_kelas'] ?? '').toString();
                            final bool isDaring = modeKelas == 'Daring';
                            final double? targetLat = (data['latitude'] as num?)?.toDouble();
                            final double? targetLng = (data['longitude'] as num?)?.toDouble();
                            final double? radiusMeter = (data['radius_meter'] as num?)?.toDouble();
                            final bool modeKetat = (data['mode_ketat'] as bool?) ?? true;

                            final bool sudahAbsenSesiIni = sesiSudahAbsen.contains(kodeSesi);
                            final String? infoIzinSesi = sesiSudahIzin[kodeSesi];
                            final bool sudahIzinSesiIni = infoIzinSesi != null;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isDaring
                                      ? [Colors.teal.shade800, Colors.teal.shade600]
                                      : [const Color(0xFF1E3A8A), const Color(0xFF2563EB)],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: (isDaring ? Colors.teal : const Color(0xFF1E3A8A)).withValues(alpha: 0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                  )
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.18),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'Pertemuan $pertemuanKe • $jenisPertemuan',
                                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.22),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          modeKelas.toUpperCase(),
                                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Icon(
                                        sudahAbsenSesiIni
                                            ? Icons.verified_rounded
                                            : sudahIzinSesiIni
                                                ? Icons.assignment_turned_in_rounded
                                                : isDaring
                                                    ? Icons.wifi_tethering
                                                    : Icons.fingerprint,
                                        color: Colors.white,
                                        size: 32,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              matkul,
                                              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                                            ),
                                            Row(
                                              children: [
                                                const Icon(Icons.vpn_key_rounded, color: Colors.white70, size: 13),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    isDaring
                                                        ? 'Kelas Daring • Wajib Token Dosen'
                                                        : 'Wajib Token Kelas, Biometrik & GPS',
                                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),

                                  if (sudahAbsenSesiIni)
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade600,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                                          SizedBox(width: 8),
                                          Text(
                                            'PRESENSI TERCATAT • KEHADIRAN DIKONFIRMASI',
                                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11.5),
                                          ),
                                        ],
                                      ),
                                    )
                                  else if (sudahIzinSesiIni)
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.shade700,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.mark_email_read_rounded, color: Colors.white, size: 20),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              'PENGAJUAN ${infoIzinSesi.toUpperCase()} TERKIRIM',
                                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11.5),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else
                                    Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: SizedBox(
                                            height: 46,
                                            child: ElevatedButton.icon(
                                              onPressed: _sedangProsesAbsen
                                                  ? null
                                                  : () => _mintaTokenDanAbsen(
                                                        kodeSesi: kodeSesi,
                                                        mataKuliah: matkul,
                                                        pertemuanKe: pertemuanKe,
                                                        jenisPertemuan: jenisPertemuan,
                                                        isDaring: isDaring,
                                                        tokenAsli: tokenAsli,
                                                        targetLat: targetLat,
                                                        targetLng: targetLng,
                                                        radiusMeter: radiusMeter,
                                                        modeKetat: modeKetat,
                                                      ),
                                              icon: Icon(
                                                Icons.vpn_key_rounded,
                                                color: isDaring ? Colors.teal.shade800 : const Color(0xFF1E3A8A),
                                                size: 18,
                                              ),
                                              label: Text(
                                                _sedangProsesAbsen ? 'MEMVERIFIKASI...' : 'ABSEN SEKARANG',
                                                style: TextStyle(
                                                  color: isDaring ? Colors.teal.shade800 : const Color(0xFF1E3A8A),
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.white,
                                                disabledBackgroundColor: Colors.white70,
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          flex: 2,
                                          child: SizedBox(
                                            height: 46,
                                            child: OutlinedButton(
                                              onPressed: () => _tampilkanDialogIzin(
                                                daftarSesiTersedia: daftarSesiBelumDiisi,
                                                kodeSesiAwal: kodeSesi,
                                              ),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: Colors.white,
                                                side: const BorderSide(color: Colors.white70, width: 1.3),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                              ),
                                              child: const Text(
                                                'IZIN / SAKIT',
                                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),

                      const SizedBox(height: 20),
                      const Text('Status Pengajuan Izin Saya', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),

                      if (izinDocs.isEmpty)
                        const Text('Belum ada riwayat pengajuan izin/sakit.', style: TextStyle(color: Colors.grey, fontSize: 12))
                      else
                        Column(
                          children: izinDocs.map((doc) {
                            final d = doc.data() as Map<String, dynamic>;
                            final status = d['status_persetujuan'] ?? 'Menunggu';
                            final int pert = d['pertemuan_ke'] ?? 1;
                            final String namaBukti = (d['nama_file_bukti'] ?? '').toString();
                            final Color badgeColor = status == 'Disetujui'
                                ? Colors.green
                                : status == 'Ditolak'
                                    ? Colors.red
                                    : Colors.orange;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: Icon(Icons.mail_outline, color: badgeColor),
                                title: Text(
                                  '${d['jenis']} - ${d['mata_kuliah']} (Pert. $pert)',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                subtitle: Text(
                                  namaBukti.isNotEmpty
                                      ? 'Alasan: ${d['alasan']}\nLampiran: $namaBukti'
                                      : 'Alasan: ${d['alasan']}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                isThreeLine: namaBukti.isNotEmpty,
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                                  child: Text(status, style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 11)),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildMiniStat(String label, String nilai, Color warna) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 3))],
      ),
      child: Column(
        children: [
          Text(nilai, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: warna)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }
}