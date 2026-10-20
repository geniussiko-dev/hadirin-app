# Laporan Progres Mingguan - Proyek Akhir PPB

## F. Format Laporan Progres

**Nama aplikasi dan kelompok:** HadirIn / Kelompok 5

**URL repository:** https://github.com/geniussiko-dev/hadirin-app

**Target yang direncanakan:** 
Menyelesaikan *kickoff* proyek, inisialisasi repositori Git dan Flutter, serta melakukan implementasi UI (*slicing*) untuk dua layar utama prioritas Sprint 1, yaitu Layar Login dan Layar Beranda Mahasiswa beserta navigasi dasarnya.

**Pekerjaan yang selesai:** 
1. Repositori GitHub berhasil dibuat (`hadirin-app`) dan `README.md` telah dilengkapi.
2. Proyek Flutter berhasil diinisialisasi dengan konfigurasi *Design System* (tema warna dan font).
3. *Package* utama seperti `flutter_riverpod`, `go_router`, dan `google_fonts` telah berhasil diunduh dan dipasang di `pubspec.yaml`.
4. Implementasi UI Layar Login selesai (menyertakan input bergaya minimalis dan tombol *pill-shaped*).
5. Implementasi UI Layar Beranda Mahasiswa selesai (menggunakan efek *overlapping card* untuk kartu "Sesi Aktif").
6. Navigasi transisi dasar dari tombol Login menuju Layar Beranda telah berhasil dihubungkan.

**Kontribusi masing-masing anggota:** 
* **Wulan Montolalu (Project Manager & QA):** Mengatur repositori Git, memecahkan kendala sistem *Developer Mode* pada Windows saat instalasi *package*, menyusun laporan progres, dan menguji aplikasi di emulator.
* **Miraycel Suoth (UI/UX Designer):** Merancang pedoman *Design System* (palet warna *Navy Blue* `#1E3A8A` dan *Off-white* `#F8F9FA`) serta merancang tata letak *floating card*.
* **Naftali Kalalo Aalung (Lead Flutter Developer):** Melakukan inisialisasi awal struktur `main.dart`, mengonfigurasi `pubspec.yaml`, mengatur `ThemeData` global, dan menyambungkan *router* navigasi antar halaman.
* **Genius Siko (Flutter Developer & QA):** Menulis kode (*slicing*) secara detail untuk komponen UI di `login_screen.dart` dan `student_dashboard.dart`.

**Bukti implementasi yang tersedia:** 
Tautan repositori GitHub yang berisi riwayat *commit*, file `README.md`, dan *source code* Flutter lengkap yang dapat dijalankan. 
**Tautan Rekaman Demo / Screenshot (Google Drive):** https://drive.google.com/drive/folders/1vp2UMZyXnoFOKlw_kHjKlTgjKOjMuZPl?usp=drive_link

**Kendala dan upaya penyelesaian:** 
**Kendala:** Saat pertama kali mengunduh *dependencies* via `flutter pub get`, muncul pesan *error* terkait *symlink* (`exit code 1`) yang menggagalkan proses instalasi *package*. 
**Penyelesaian:** Membuka pengaturan Windows (`ms-settings:developers`) dan mengaktifkan opsi "Developer Mode" untuk mengizinkan pembuatan *symlink* oleh *environment* Flutter, kemudian mengulang proses `flutter pub get` hingga berhasil 100%.

**Pekerjaan yang belum selesai:** 
1. Integrasi otentikasi *login* betulan menggunakan Firebase Auth (saat ini *login* masih bersifat navigasi UI statis).
2. Pemisahan komponen visual yang panjang (*widget extraction*) ke file terpisah agar kode di layar beranda lebih modular.

**Target untuk pertemuan berikutnya:** 
Mengonfigurasi Firebase ke dalam aplikasi (Firebase Core & Auth), merapikan struktur kode dengan memecah *widget*, dan mulai melakukan *slicing* halaman ketiga (Layar Pemindai QR berbasis *Camera*).
