import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUsersTab extends StatefulWidget {
  const AdminUsersTab({super.key});

  @override
  State<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<AdminUsersTab> {
  String _filterRole = 'Semua';
  String _kataKunciCari = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Membuat akun di Firebase Auth menggunakan Secondary App agar Admin tidak ter-logout
  Future<void> _buatAkunAuthSekunder(String email, String password) async {
    FirebaseApp? secondaryApp;
    try {
      secondaryApp = await Firebase.initializeApp(
        name: 'SecondaryUserCreator_${DateTime.now().millisecondsSinceEpoch}',
        options: Firebase.app().options,
      );
      final FirebaseAuth secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await secondaryAuth.signOut();
    } finally {
      await secondaryApp?.delete();
    }
  }

  // Dialog Tambah Pengguna Satuan (dengan Tombol Mata Password & tanpa hintText contoh)
  void _tampilkanDialogTambahAkun() {
    String roleDipilih = 'Mahasiswa';
    String semesterDipilih = '5';
    bool obscurePassword = true;
    bool sedangMenyimpan = false;

    final TextEditingController namaController = TextEditingController();
    final TextEditingController nomorIndukController = TextEditingController();
    final TextEditingController emailController = TextEditingController();
    final TextEditingController passwordController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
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
          content: SizedBox(
            width: MediaQuery.of(context).size.width,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Peran Pengguna',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: ['Mahasiswa', 'Dosen'].map((role) {
                      final bool selected = roleDipilih == role;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: role == 'Mahasiswa' ? 8 : 0),
                          child: ChoiceChip(
                            label: Center(child: Text(role)),
                            selected: selected,
                            selectedColor: const Color(0xFF1E3A8A),
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : Colors.black87,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                            onSelected: (_) => setDialogState(() => roleDipilih = role),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  TextField(
                    controller: namaController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: nomorIndukController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: roleDipilih == 'Mahasiswa' ? 'NIM' : 'NIP / NIDN',
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),

                  if (roleDipilih == 'Mahasiswa') ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: semesterDipilih,
                      decoration: const InputDecoration(
                        labelText: 'Semester',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: List.generate(8, (i) => '${i + 1}')
                          .map((s) => DropdownMenuItem(value: s, child: Text('Semester $s')))
                          .toList(),
                      onChanged: (val) => setDialogState(() => semesterDipilih = val!),
                    ),
                  ],
                  const SizedBox(height: 12),

                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Institusi',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Kolom Kata Sandi Awal dengan Tombol Mata (Show/Hide Password)
                  TextField(
                    controller: passwordController,
                    obscureText: obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Kata Sandi Awal (Min. 6 karakter)',
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      suffixIcon: IconButton(
                        tooltip: obscurePassword ? 'Tampilkan Sandi' : 'Sembunyikan Sandi',
                        icon: Icon(
                          obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          color: const Color(0xFF1E3A8A),
                        ),
                        onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                      ),
                    ),
                  ),
                ],
              ),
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
              ),
              onPressed: sedangMenyimpan
                  ? null
                  : () async {
                      final String nama = namaController.text.trim();
                      final String nomorInduk = nomorIndukController.text.trim();
                      final String email = emailController.text.trim().toLowerCase();
                      final String password = passwordController.text.trim();

                      if (nama.isEmpty || nomorInduk.isEmpty || email.isEmpty || password.length < 6) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Lengkapi semua kolom dan pastikan sandi minimal 6 karakter!'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => sedangMenyimpan = true);

                      try {
                        await _buatAkunAuthSekunder(email, password);

                        final Map<String, dynamic> dataUser = {
                          'nama': nama,
                          'email': email,
                          'role': roleDipilih,
                          'prodi': 'Pendidikan Teknologi Informasi & Komunikasi',
                          'dibuat_pada': FieldValue.serverTimestamp(),
                        };

                        if (roleDipilih == 'Mahasiswa') {
                          dataUser['nim'] = nomorInduk;
                          dataUser['semester'] = semesterDipilih;
                        } else {
                          dataUser['nip'] = nomorInduk;
                        }

                        await FirebaseFirestore.instance.collection('users').doc(email).set(dataUser);

                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Akun $roleDipilih ($nama) berhasil ditambahkan!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } on FirebaseAuthException catch (e) {
                        String pesan = 'Gagal membuat akun.';
                        if (e.code == 'email-already-in-use') {
                          pesan = 'Email tersebut sudah terdaftar di sistem!';
                        } else if (e.code == 'invalid-email') {
                          pesan = 'Format email tidak valid!';
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(pesan), backgroundColor: Colors.red),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Terjadi kesalahan: $e'), backgroundColor: Colors.red),
                          );
                        }
                      } finally {
                        if (context.mounted) {
                          setDialogState(() => sedangMenyimpan = false);
                        }
                      }
                    },
              child: Text(sedangMenyimpan ? 'Menyimpan...' : 'Simpan Akun'),
            ),
          ],
        ),
      ),
    );
  }

  // Dialog Import Massal CSV Pengguna
  void _tampilkanDialogImportCsv() {
    final TextEditingController csvController = TextEditingController();
    bool sedangImport = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          title: const Row(
            children: [
              Icon(Icons.upload_file_rounded, color: Color(0xFF1E3A8A)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Import Massal Pengguna (CSV)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: MediaQuery.of(context).size.width,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Format per baris:\nNama,NIM_atau_NIP,Email,Password,Role,Semester',
                    style: TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: csvController,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Tempel Data CSV di Sini',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: sedangImport ? null : () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
              ),
              onPressed: sedangImport
                  ? null
                  : () async {
                      final barisList = csvController.text
                          .trim()
                          .split('\n')
                          .where((b) => b.trim().isNotEmpty)
                          .toList();

                      if (barisList.isEmpty) return;
                      setDialogState(() => sedangImport = true);

                      int berhasil = 0;
                      for (final baris in barisList) {
                        final kolom = baris.split(',').map((k) => k.trim()).toList();
                        if (kolom.length < 5) continue;

                        final String nama = kolom[0];
                        final String nomorInduk = kolom[1];
                        final String email = kolom[2].toLowerCase();
                        final String password = kolom[3];
                        final String role = kolom[4].toLowerCase() == 'dosen' ? 'Dosen' : 'Mahasiswa';
                        final String semester = kolom.length >= 6 && kolom[5].isNotEmpty ? kolom[5] : '5';

                        try {
                          await _buatAkunAuthSekunder(email, password);
                          final Map<String, dynamic> dataUser = {
                            'nama': nama,
                            'email': email,
                            'role': role,
                            'prodi': 'Pendidikan Teknologi Informasi & Komunikasi',
                            'dibuat_pada': FieldValue.serverTimestamp(),
                          };
                          if (role == 'Mahasiswa') {
                            dataUser['nim'] = nomorInduk;
                            dataUser['semester'] = semester;
                          } else {
                            dataUser['nip'] = nomorInduk;
                          }
                          await FirebaseFirestore.instance.collection('users').doc(email).set(dataUser);
                          berhasil++;
                        } catch (_) {}
                      }

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('$berhasil dari ${barisList.length} akun berhasil diimpor!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
              child: Text(sedangImport ? 'Memproses...' : 'Mulai Import'),
            ),
          ],
        ),
      ),
    );
  }

  // Dialog Edit Profil / Semester Pengguna
  void _tampilkanDialogEditUser(String docId, Map<String, dynamic> data) {
    final String role = data['role'] ?? 'Mahasiswa';
    final TextEditingController namaController = TextEditingController(text: data['nama'] ?? '');
    final TextEditingController nomorIndukController = TextEditingController(
      text: role == 'Mahasiswa' ? (data['nim'] ?? '') : (data['nip'] ?? ''),
    );
    String semesterDipilih = (data['semester'] ?? '5').toString();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Edit Data $role', style: const TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: namaController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nomorIndukController,
                  decoration: InputDecoration(
                    labelText: role == 'Mahasiswa' ? 'NIM' : 'NIP / NIDN',
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (role == 'Mahasiswa') ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: ['1', '2', '3', '4', '5', '6', '7', '8'].contains(semesterDipilih)
                        ? semesterDipilih
                        : '5',
                    decoration: const InputDecoration(
                      labelText: 'Semester',
                      border: OutlineInputBorder(),
                    ),
                    items: List.generate(8, (i) => '${i + 1}')
                        .map((s) => DropdownMenuItem(value: s, child: Text('Semester $s')))
                        .toList(),
                    onChanged: (val) => setDialogState(() => semesterDipilih = val!),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final Map<String, dynamic> updateData = {
                  'nama': namaController.text.trim(),
                };
                if (role == 'Mahasiswa') {
                  updateData['nim'] = nomorIndukController.text.trim();
                  updateData['semester'] = semesterDipilih;
                } else {
                  updateData['nip'] = nomorIndukController.text.trim();
                }

                await FirebaseFirestore.instance.collection('users').doc(docId).update(updateData);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Data pengguna diperbarui!'), backgroundColor: Colors.green),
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

  Future<void> _hapusPengguna(String docId, String nama) async {
    final bool? konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Pengguna', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Hapus data $nama ($docId) dari sistem?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi == true) {
      await FirebaseFirestore.instance.collection('users').doc(docId).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Data $nama berhasil dihapus.'), backgroundColor: Colors.orange),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Panel Pencarian, Filter & Tombol Tambah
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E3A8A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _tampilkanDialogTambahAkun,
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: const Text('Tambah Akun', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1E3A8A),
                        side: const BorderSide(color: Color(0xFF1E3A8A)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _tampilkanDialogImportCsv,
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('Import CSV', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _kataKunciCari = val.trim().toLowerCase()),
                decoration: InputDecoration(
                  labelText: 'Cari Nama, NIM, NIP, atau Email',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _kataKunciCari.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _kataKunciCari = '');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: ['Semua', 'Mahasiswa', 'Dosen'].map((role) {
                  final bool selected = _filterRole == role;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        role,
                        style: TextStyle(
                          fontSize: 12,
                          color: selected ? Colors.white : Colors.black87,
                        ),
                      ),
                      selected: selected,
                      selectedColor: const Color(0xFF1E3A8A),
                      onSelected: (_) => setState(() => _filterRole = role),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),

        // Daftar Pengguna Real-Time
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final allDocs = snapshot.data?.docs ?? [];
              final filteredDocs = allDocs.where((doc) {
                final d = doc.data() as Map<String, dynamic>;
                final String role = (d['role'] ?? 'Mahasiswa').toString();
                if (role == 'Admin') return false;
                if (_filterRole != 'Semua' && role != _filterRole) return false;

                if (_kataKunciCari.isNotEmpty) {
                  final String nama = (d['nama'] ?? '').toString().toLowerCase();
                  final String nim = (d['nim'] ?? '').toString().toLowerCase();
                  final String nip = (d['nip'] ?? '').toString().toLowerCase();
                  final String email = doc.id.toLowerCase();
                  return nama.contains(_kataKunciCari) ||
                      nim.contains(_kataKunciCari) ||
                      nip.contains(_kataKunciCari) ||
                      email.contains(_kataKunciCari);
                }
                return true;
              }).toList();

              if (filteredDocs.isEmpty) {
                return const Center(
                  child: Text('Tidak ada data pengguna yang sesuai.', style: TextStyle(color: Colors.grey)),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredDocs.length,
                itemBuilder: (context, index) {
                  final doc = filteredDocs[index];
                  final d = doc.data() as Map<String, dynamic>;
                  final String nama = d['nama'] ?? doc.id;
                  final String role = d['role'] ?? 'Mahasiswa';
                  final String infoNomor = role == 'Mahasiswa'
                      ? 'NIM: ${d['nim'] ?? '-'} • Sem. ${d['semester'] ?? '-'}'
                      : 'NIP: ${d['nip'] ?? '-'}';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: role == 'Dosen' ? Colors.indigo : const Color(0xFF1E3A8A),
                        child: Icon(
                          role == 'Dosen' ? Icons.school : Icons.person,
                          color: Colors.white,
                        ),
                      ),
                      title: Text(nama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      subtitle: Text('$role • $infoNomor\n${doc.id}', style: const TextStyle(fontSize: 11.5)),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit Data',
                            icon: const Icon(Icons.edit_outlined, color: Color(0xFF1E3A8A), size: 20),
                            onPressed: () => _tampilkanDialogEditUser(doc.id, d),
                          ),
                          IconButton(
                            tooltip: 'Hapus Pengguna',
                            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                            onPressed: () => _hapusPengguna(doc.id, nama),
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
    );
  }
}