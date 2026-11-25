# Hadirin App — Sistem Presensi Perkuliahan Terpadu

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%26%20Firestore-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)

**Hadirin App** adalah aplikasi presensi perkuliahan berbasis mobile yang dibangun menggunakan **Flutter** dan **Firebase**. Aplikasi ini dirancang untuk meningkatkan validitas kehadiran mahasiswa melalui verifikasi berlapis—menggabungkan **Token Kelas Dinamis**, **Autentikasi Biometrik / Kunci Perangkat**, **Validasi Geofencing GPS**, serta **Penguncian Perangkat (Anti-Titip Absen)**.

---

## Fitur Utama

### 1. Portal Mahasiswa
* **Presensi Berlapis (Multi-Factor Attendance):**
  * **Token Sesi 6 Digit:** Mahasiswa wajib memasukkan token acak yang dibuka secara langsung oleh Dosen di kelas.
  * **Geofencing Kampus (Luring & Daring):** Validasi koordinat GPS real-time untuk perkuliahan tatap muka (*Luring*) serta fleksibilitas lokasi untuk perkuliahan jarak jauh (*Daring*).
  * **Autentikasi Biometrik:** Verifikasi menggunakan sidik jari (`local_auth`) atau PIN/Pola keamanan perangkat.
  * **Anti-Titip Absen (`Device Lock`):** Pembatasan 1 perangkat fisik per 1 akun mahasiswa pada setiap sesi perkuliahan.
* **Pengajuan Izin & Sakit Terintegrasi:**
  * Pengajuan izin atau sakit langsung dari aplikasi dengan lampiran bukti foto surat dokter dari galeri maupun tautan dokumen (PDF/Word/Google Drive).
  * Sinkronisasi status otomatis agar mencegah duplikasi antara presensi hadir dan pengajuan izin pada mata kuliah yang sama.
* **Jadwal & Riwayat Kehadiran:** Pemantauan persentase kehadiran, jadwal perkuliahan aktif, serta status persetujuan izin secara real-time.

### 2. Portal Dosen
* **Manajemen Sesi Perkuliahan:** Membuka dan menutup sesi presensi berdasarkan mata kuliah, pertemuan ke-$n$, jenis pertemuan, dan mode kelas (*Luring* / *Daring*) dengan pembuatan token 6 digit otomatis.
* **Monitoring Kehadiran Real-Time:** Memantau daftar mahasiswa yang hadir lengkap dengan metode verifikasi, jarak lokasi, dan stempel waktu.
* **Verifikasi Pengajuan Izin:** Meninjau alasan serta lampiran bukti sakit/izin mahasiswa untuk disetujui atau ditolak secara langsung.

### 3. Panel Administrator
* **Manajemen Pengguna & Peran (RBAC):** Pengelolaan akun Mahasiswa, Dosen, dan Admin.
* **Manajemen Mata Kuliah & Import CSV:** Penambahan mata kuliah secara manual maupun unggah massal melalui berkas `.csv`.
* **Layanan Bantuan & Chat Terpadu:** Pusat komunikasi bantuan kendala teknis langsung di dalam aplikasi.

---

## Arsitektur & Struktur Proyek

```text
lib/
├── main.dart                     # Inisialisasi Firebase & routing utama berbasis peran
├── firebase_options.dart         # Konfigurasi koneksi proyek Firebase
├── services/
│   ├── user_service.dart         # Manajemen profil & peran pengguna (Mahasiswa/Dosen/Admin)
│   ├── location_service.dart     # Validasi koordinat GPS & perhitungan radius geofencing
│   └── device_service.dart       # Identifikasi unik perangkat untuk pencegahan titip absen
└── screens/
    ├── shared/
    │   └── login_screen.dart     # Halaman autentikasi & pengalihan dashboard
    ├── mahasiswa/
    │   ├── student_dashboard.dart
    │   ├── mhs_home_tab.dart     # Presensi token, biometrik, GPS & pengajuan izin/sakit
    │   ├── mhs_jadwal_tab.dart   # Jadwal perkuliahan
    │   ├── mhs_riwayat_tab.dart  # Riwayat & statistik kehadiran
    │   └── mhs_profil_tab.dart   # Profil akademik mahasiswa
    ├── dosen/
    │   └── ...                   # Dashboard pembukaan sesi, rekap & persetujuan izin
    └── admin/
        ├── admin_dashboard.dart
        ├── admin_home_tab.dart   # Ringkasan statistik sistem
        ├── admin_matkul_tab.dart # Manajemen mata kuliah & import CSV
        ├── admin_users_tab.dart  # Manajemen data pengguna
        └── admin_chat_tab.dart   # Pusat pesan bantuan pengguna