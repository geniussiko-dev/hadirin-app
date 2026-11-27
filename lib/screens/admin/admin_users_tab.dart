import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../firebase_options.dart';

class AdminUsersTab extends StatefulWidget {
  const AdminUsersTab({super.key});

  @override
  State<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<AdminUsersTab> {
  final TextEditingController _searchController = TextEditingController();
  String _filterRole = 'semua';

  final List<TextInputFormatter> _namaUmumFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s]")),
  ];

  final List<TextInputFormatter> _namaDosenFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s.,'-]")),
  ];

  final List<TextInputFormatter> _nomorIndukFormatters = [
    FilteringTextInputFormatter.digitsOnly,
  ];

  bool _isNamaValid(String nama, {required bool isDosen}) {
    final String trimmed = nama.trim();
    if (trimmed.length < 3) return false;
    final bool adaHuruf = RegExp(r'[a-zA-Z]{2,}').hasMatch(trimmed);
    final bool adaAngka = RegExp(r'[0-9]').hasMatch(trimmed);
    if (!adaHuruf || adaAngka) return false;

    if (isDosen) {
      return RegExp(r"^[a-zA-Z\s.,'-]+$").hasMatch(trimmed);
    }
    return RegExp(r"^[a-zA-Z\s]+$").hasMatch(trimmed);
  }

  bool _isNomorIndukValid(String nomor) {
    return RegExp(r'^[0-9]{5,25}$').hasMatch(nomor.trim());
  }

  Future<String> _buatAkunAuthSekunder(String email, String password) async {
    FirebaseApp? secondaryApp;
    try {
      secondaryApp = await Firebase.initializeApp(
        name: 'SecondaryUserCreator_${DateTime.now().millisecondsSinceEpoch}',
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final FirebaseAuth secondaryAuth =
          FirebaseAuth.instanceFor(app: secondaryApp);
      final UserCredential cred =
          await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final String uid = cred.user!.uid;
      await secondaryAuth.signOut();
      return uid;
    } finally {
      if (secondaryApp != null) {
        await secondaryApp.delete();
      }
    }
  }

  void _tampilkanDialogTambahAkun() {
    String roleDipilih = 'mahasiswa';
    String semesterDipilih = 'Semester 1';
    bool obscurePass = true;
    bool sedangMenyimpan = false;

    final TextEditingController namaController = TextEditingController();
    final TextEditingController nomorIndukController = TextEditingController();
    final TextEditingController emailController = TextEditingController();
    final TextEditingController passwordController = TextEditingController();

    final List<String> daftarSemester = List.generate(
      14,
      (index) => 'Semester ${index + 1}',
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final bool isMahasiswa = roleDipilih == 'mahasiswa';
          final bool isDosen = roleDipilih == 'dosen';
          final bool isAdmin = roleDipilih == 'admin';

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Row(
              children: [
                Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF1E3A8A)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tambah Pengguna Baru',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Peran Pengguna',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildRoleSelectorChip(
                          label: 'Mahasiswa',
                          selected: isMahasiswa,
                          onTap: () {
                            setDialogState(() {
                              roleDipilih = 'mahasiswa';
                              namaController.clear();
                              nomorIndukController.clear();
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildRoleSelectorChip(
                          label: 'Dosen',
                          selected: isDosen,
                          onTap: () {
                            setDialogState(() {
                              roleDipilih = 'dosen';
                              namaController.clear();
                              nomorIndukController.clear();
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildRoleSelectorChip(
                          label: 'Admin',
                          selected: isAdmin,
                          onTap: () {
                            setDialogState(() {
                              roleDipilih = 'admin';
                              namaController.clear();
                              nomorIndukController.clear();
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: namaController,
                    textCapitalization: TextCapitalization.words,
                    inputFormatters:
                        isDosen ? _namaDosenFormatters : _namaUmumFormatters,
                    decoration: InputDecoration(
                      labelText: isDosen ? 'Nama & Gelar Dosen' : 'Nama Lengkap',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!isAdmin) ...[
                    TextField(
                      controller: nomorIndukController,
                      keyboardType: TextInputType.number,
                      inputFormatters: _nomorIndukFormatters,
                      decoration: InputDecoration(
                        labelText: isMahasiswa ? 'NIM' : 'NIP',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (isMahasiswa) ...[
                    DropdownButtonFormField<String>(
                      initialValue: semesterDipilih,
                      decoration: InputDecoration(
                        labelText: 'Semester',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: daftarSemester
                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => semesterDipilih = val);
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email Institusi',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordController,
                    obscureText: obscurePass,
                    decoration: InputDecoration(
                      labelText: 'Kata Sandi Awal (Min. 6 karakter)',
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscurePass
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () =>
                            setDialogState(() => obscurePass = !obscurePass),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: sedangMenyimpan ? null : () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: sedangMenyimpan
                    ? null
                    : () async {
                        final String nama = namaController.text.trim();
                        final String nomorInduk = nomorIndukController.text.trim();
                        final String email = emailController.text.trim();
                        final String password = passwordController.text.trim();

                        if (!_isNamaValid(nama, isDosen: isDosen)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isDosen
                                    ? 'Nama dosen wajib huruf (minimal 3 karakter, tanpa angka)!'
                                    : 'Nama lengkap wajib huruf (minimal 3 karakter, tanpa angka/simbol)!',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        if (!isAdmin && !_isNomorIndukValid(nomorInduk)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${isMahasiswa ? 'NIM' : 'NIP'} wajib berupa angka (5–25 digit)!',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        if (email.isEmpty || !email.contains('@')) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Masukkan format email institusi yang valid!'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        if (password.length < 6) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Kata sandi minimal 6 karakter!'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        setDialogState(() => sedangMenyimpan = true);

                        try {
                          final String uidBaru =
                              await _buatAkunAuthSekunder(email, password);

                          final Map<String, dynamic> dataUser = {
                            'uid': uidBaru,
                            'nama': nama,
                            'email': email,
                            'role': roleDipilih,
                            'created_at': FieldValue.serverTimestamp(),
                          };

                          if (isMahasiswa) {
                            dataUser['nim'] = nomorInduk;
                            dataUser['semester'] =
                                semesterDipilih.replaceAll('Semester ', '');
                          } else if (isDosen) {
                            dataUser['nip'] = nomorInduk;
                          }

                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(uidBaru)
                              .set(dataUser);

                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Akun ${roleDipilih.toUpperCase()} ($nama) berhasil ditambahkan!',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } on FirebaseAuthException catch (e) {
                          setDialogState(() => sedangMenyimpan = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  e.code == 'email-already-in-use'
                                      ? 'Email tersebut sudah terdaftar!'
                                      : 'Gagal membuat akun: ${e.message}',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => sedangMenyimpan = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Terjadi kesalahan: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                child: Text(sedangMenyimpan ? 'Menyimpan...' : 'Simpan Akun'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _tampilkanDialogEditUser(String docId, Map<String, dynamic> data) {
    final String role = (data['role'] ?? 'mahasiswa').toString().toLowerCase();
    final bool isMahasiswa = role == 'mahasiswa';
    final bool isDosen = role == 'dosen';
    final bool isAdmin = role == 'admin';

    final TextEditingController namaController =
        TextEditingController(text: (data['nama'] ?? '').toString());
    final TextEditingController nomorIndukController = TextEditingController(
      text: (isMahasiswa ? (data['nim'] ?? '') : (data['nip'] ?? '')).toString(),
    );

    String rawSem = (data['semester'] ?? '1').toString();
    if (!rawSem.startsWith('Semester')) {
      rawSem = 'Semester $rawSem';
    }
    final List<String> daftarSemester =
        List.generate(14, (index) => 'Semester ${index + 1}');
    String semesterDipilih =
        daftarSemester.contains(rawSem) ? rawSem : 'Semester 1';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            isMahasiswa
                ? 'Edit Data Mahasiswa'
                : isDosen
                    ? 'Edit Data Dosen'
                    : 'Edit Data Admin',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: namaController,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters:
                      isDosen ? _namaDosenFormatters : _namaUmumFormatters,
                  decoration: InputDecoration(
                    labelText: 'Nama Lengkap',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                if (!isAdmin) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: nomorIndukController,
                    keyboardType: TextInputType.number,
                    inputFormatters: _nomorIndukFormatters,
                    decoration: InputDecoration(
                      labelText: isMahasiswa ? 'NIM' : 'NIP',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
                if (isMahasiswa) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: semesterDipilih,
                    decoration: InputDecoration(
                      labelText: 'Semester',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: daftarSemester
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => semesterDipilih = val);
                    },
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              onPressed: () async {
                final String namaBaru = namaController.text.trim();
                final String nomorBaru = nomorIndukController.text.trim();

                if (!_isNamaValid(namaBaru, isDosen: isDosen)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Nama wajib diisi huruf (tanpa angka/simbol)!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (!isAdmin && !_isNomorIndukValid(nomorBaru)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${isMahasiswa ? 'NIM' : 'NIP'} wajib berupa angka!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final Map<String, dynamic> updateData = {'nama': namaBaru};
                if (isMahasiswa) {
                  updateData['nim'] = nomorBaru;
                  updateData['semester'] =
                      semesterDipilih.replaceAll('Semester ', '');
                } else if (isDosen) {
                  updateData['nip'] = nomorBaru;
                }

                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(docId)
                    .update(updateData);

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Data pengguna berhasil diperbarui!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _importCsvPengguna() {
    final TextEditingController csvController = TextEditingController();
    bool sedangProses = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text(
            'Import Massal Pengguna (CSV)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tempel baris data dengan format:\nrole,nama,nim_atau_nip,email,semester,password',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: csvController,
                  maxLines: 6,
                  decoration: InputDecoration(
                    hintText:
                        'mahasiswa,Budi Santoso,24208010,budi@unima.ac.id,5,hadirin123',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: sedangProses ? null : () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
              ),
              onPressed: sedangProses
                  ? null
                  : () async {
                      final String rawText = csvController.text.trim();
                      if (rawText.isEmpty) return;

                      setDialogState(() => sedangProses = true);
                      final List<String> lines =
                          const LineSplitter().convert(rawText);

                      int berhasil = 0;
                      int dilewati = 0;

                      for (final line in lines) {
                        final String cleanLine = line.trim();
                        if (cleanLine.isEmpty ||
                            cleanLine.toLowerCase().startsWith('role,')) {
                          continue;
                        }
                        final List<String> cols = cleanLine.split(',');
                        if (cols.length < 4) {
                          dilewati++;
                          continue;
                        }

                        final String role = cols[0].trim().toLowerCase();
                        final String nama = cols[1].trim();
                        final String nomor = cols[2].trim();
                        final String email = cols[3].trim();
                        final String semester =
                            cols.length > 4 ? cols[4].trim() : '1';
                        final String password =
                            cols.length > 5 && cols[5].trim().length >= 6
                                ? cols[5].trim()
                                : 'hadirin123';

                        final bool isDosen = role == 'dosen';
                        final bool isAdmin = role == 'admin';

                        if (!_isNamaValid(nama, isDosen: isDosen) ||
                            (!isAdmin && !_isNomorIndukValid(nomor)) ||
                            !email.contains('@')) {
                          dilewati++;
                          continue;
                        }

                        try {
                          final String uid =
                              await _buatAkunAuthSekunder(email, password);
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(uid)
                              .set({
                            'uid': uid,
                            'role': isAdmin
                                ? 'admin'
                                : (isDosen ? 'dosen' : 'mahasiswa'),
                            'nama': nama,
                            if (role == 'mahasiswa') 'nim': nomor,
                            if (role == 'mahasiswa') 'semester': semester,
                            if (isDosen) 'nip': nomor,
                            'email': email,
                            'created_at': FieldValue.serverTimestamp(),
                          });
                          berhasil++;
                        } catch (_) {
                          dilewati++;
                        }
                      }

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Import selesai: $berhasil berhasil, $dilewati dilewati.',
                            ),
                            backgroundColor:
                                berhasil > 0 ? Colors.green : Colors.orange,
                          ),
                        );
                      }
                    },
              child: Text(sedangProses ? 'Memproses...' : 'Import Sekarang'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _hapusUser(String docId, String nama) async {
    final bool? konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Pengguna'),
        content: Text('Yakin ingin menghapus data "$nama" dari daftar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi == true) {
      await FirebaseFirestore.instance.collection('users').doc(docId).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data pengguna dihapus.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  Widget _buildRoleSelectorChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1E3A8A) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFF1E3A8A) : Colors.grey.shade400,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.black87,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _tampilkanDialogTambahAkun,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text('Tambah Akun'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _importCsvPengguna,
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: const Text('Import CSV'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1E3A8A),
                    side: const BorderSide(color: Color(0xFF1E3A8A)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Cari Nama, NIM, NIP, atau Email',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final roleItem in ['semua', 'mahasiswa', 'dosen', 'admin'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        roleItem[0].toUpperCase() + roleItem.substring(1),
                      ),
                      selected: _filterRole == roleItem,
                      onSelected: (_) => setState(() => _filterRole = roleItem),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                final String keyword = _searchController.text.trim().toLowerCase();

                final filtered = docs.where((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  final String role = (d['role'] ?? 'mahasiswa').toString().toLowerCase();
                  if (_filterRole != 'semua' && role != _filterRole) return false;

                  if (keyword.isEmpty) return true;
                  final String nama = (d['nama'] ?? '').toString().toLowerCase();
                  final String nim = (d['nim'] ?? '').toString().toLowerCase();
                  final String nip = (d['nip'] ?? '').toString().toLowerCase();
                  final String email = (d['email'] ?? '').toString().toLowerCase();

                  return nama.contains(keyword) ||
                      nim.contains(keyword) ||
                      nip.contains(keyword) ||
                      email.contains(keyword);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('Tidak ada data pengguna ditemukan.', style: TextStyle(color: Colors.grey)),
                  );
                }

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final doc = filtered[index];
                    final d = doc.data() as Map<String, dynamic>;
                    final String role = (d['role'] ?? 'mahasiswa').toString().toLowerCase();
                    final String nama = (d['nama'] ?? '-').toString();
                    final String email = (d['email'] ?? '-').toString();

                    String subtitleInfo = email;
                    IconData ikonRole = Icons.person;
                    if (role == 'mahasiswa') {
                      subtitleInfo =
                          'Mahasiswa • NIM: ${d['nim'] ?? '-'} • Sem. ${d['semester'] ?? '-'}\n$email';
                      ikonRole = Icons.person;
                    } else if (role == 'dosen') {
                      subtitleInfo = 'Dosen • NIP: ${d['nip'] ?? '-'}\n$email';
                      ikonRole = Icons.school;
                    } else if (role == 'admin') {
                      subtitleInfo = 'Administrator Sistem\n$email';
                      ikonRole = Icons.admin_panel_settings;
                    }

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                          child: Icon(ikonRole, color: const Color(0xFF1E3A8A)),
                        ),
                        title: Text(
                          nama,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        subtitle: Text(subtitleInfo, style: const TextStyle(fontSize: 12)),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, color: Color(0xFF1E3A8A)),
                              onPressed: () => _tampilkanDialogEditUser(doc.id, d),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _hapusUser(doc.id, nama),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}