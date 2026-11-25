import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminMatkulTab extends StatefulWidget {
  const AdminMatkulTab({super.key});

  @override
  State<AdminMatkulTab> createState() => _AdminMatkulTabState();
}

class _AdminMatkulTabState extends State<AdminMatkulTab> {
  String _filterSemester = 'Semua';
  String _kataKunciCari = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _tampilkanDialogFormMatkul({String? docId, Map<String, dynamic>? dataLama}) {
    final bool isEdit = docId != null;
    final TextEditingController kodeController = TextEditingController(text: dataLama?['kode_mk'] ?? '');
    final TextEditingController namaController = TextEditingController(text: dataLama?['nama_matkul'] ?? '');
    final TextEditingController sksController = TextEditingController(text: (dataLama?['sks'] ?? '3').toString());
    final TextEditingController hariController = TextEditingController(text: dataLama?['hari'] ?? '');
    final TextEditingController jamController = TextEditingController(text: dataLama?['jam'] ?? '');
    final TextEditingController ruanganController = TextEditingController(text: dataLama?['ruangan'] ?? '');

    String semesterDipilih = (dataLama?['semester'] ?? '5').toString();
    String? emailDosenDipilih = dataLama?['email_dosen'];
    String namaDosenDipilih = dataLama?['nama_dosen'] ?? '';
    bool sedangMenyimpan = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          title: Row(
            children: [
              Icon(isEdit ? Icons.edit_note_rounded : Icons.library_add_rounded, color: const Color(0xFF1E3A8A)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isEdit ? 'Edit Mata Kuliah' : 'Tambah Mata Kuliah Baru',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: MediaQuery.of(context).size.width,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: kodeController,
                    enabled: !isEdit,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Kode Mata Kuliah',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: namaController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama Mata Kuliah',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: ['1', '2', '3', '4', '5', '6', '7', '8'].contains(semesterDipilih)
                              ? semesterDipilih
                              : '5',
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
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 90,
                        child: TextField(
                          controller: sksController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'SKS',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Pilih Dosen Pengampu dari Koleksi Users
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .where('role', isEqualTo: 'Dosen')
                        .snapshots(),
                    builder: (context, dosenSnap) {
                      final dosenDocs = dosenSnap.data?.docs ?? [];
                      if (dosenDocs.isEmpty) {
                        return const Text(
                          'Belum ada akun Dosen terdaftar. Tambahkan akun Dosen terlebih dahulu.',
                          style: TextStyle(fontSize: 12, color: Colors.orange),
                        );
                      }

                      final bool adaDiList = dosenDocs.any((d) => d.id == emailDosenDipilih);
                      if (!adaDiList) {
                        emailDosenDipilih = dosenDocs.first.id;
                        namaDosenDipilih =
                            (dosenDocs.first.data() as Map<String, dynamic>)['nama'] ?? emailDosenDipilih!;
                      }

                      return DropdownButtonFormField<String>(
                        value: emailDosenDipilih,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Dosen Pengampu',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: dosenDocs.map((d) {
                          final data = d.data() as Map<String, dynamic>;
                          return DropdownMenuItem<String>(
                            value: d.id,
                            child: Text(
                              '${data['nama'] ?? d.id} (${d.id})',
                              style: const TextStyle(fontSize: 12.5),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          final terpilih = dosenDocs.firstWhere((d) => d.id == val);
                          setDialogState(() {
                            emailDosenDipilih = val;
                            namaDosenDipilih = (terpilih.data() as Map<String, dynamic>)['nama'] ?? val!;
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hariController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Hari',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: jamController,
                          decoration: const InputDecoration(
                            labelText: 'Jam',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ruanganController,
                    decoration: const InputDecoration(
                      labelText: 'Ruangan / Lab',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                      final String kode = kodeController.text.trim().toUpperCase();
                      final String nama = namaController.text.trim();
                      final String hari = hariController.text.trim();
                      final String jam = jamController.text.trim();
                      final String ruangan = ruanganController.text.trim();

                      if (kode.isEmpty || nama.isEmpty || emailDosenDipilih == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Kode MK, Nama Mata Kuliah, dan Dosen wajib diisi!'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => sedangMenyimpan = true);
                      try {
                        await FirebaseFirestore.instance.collection('mata_kuliah').doc(kode).set({
                          'kode_mk': kode,
                          'nama_matkul': nama,
                          'semester': semesterDipilih,
                          'sks': int.tryParse(sksController.text.trim()) ?? 3,
                          'hari': hari.isNotEmpty ? hari : 'Senin',
                          'jam': jam.isNotEmpty ? jam : '08:00 - 10:30',
                          'ruangan': ruangan.isNotEmpty ? ruangan : 'Lab Komputer PTIK',
                          'email_dosen': emailDosenDipilih,
                          'nama_dosen': namaDosenDipilih,
                          'total_pertemuan': 16,
                          'diperbarui_pada': FieldValue.serverTimestamp(),
                        }, SetOptions(merge: true));

                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isEdit ? 'Mata kuliah $nama diperbarui!' : 'Mata kuliah $nama berhasil ditambahkan!',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } finally {
                        if (context.mounted) setDialogState(() => sedangMenyimpan = false);
                      }
                    },
              child: Text(sedangMenyimpan ? 'Menyimpan...' : 'Simpan MK'),
            ),
          ],
        ),
      ),
    );
  }

  void _tampilkanDialogImportCsvMatkul() {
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
                  'Import Massal Mata Kuliah (CSV)',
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
                    'Format per baris:\nKodeMK,NamaMatkul,Semester,SKS,EmailDosen,Hari,Jam,Ruangan',
                    style: TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: csvController,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Tempel Data CSV Mata Kuliah',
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

                        final String kode = kolom[0].toUpperCase();
                        final String nama = kolom[1];
                        final String semester = kolom[2];
                        final int sks = int.tryParse(kolom[3]) ?? 3;
                        final String emailDosen = kolom[4].toLowerCase();
                        final String hari = kolom.length >= 6 && kolom[5].isNotEmpty ? kolom[5] : 'Senin';
                        final String jam = kolom.length >= 7 && kolom[6].isNotEmpty ? kolom[6] : '08:00 - 10:30';
                        final String ruangan = kolom.length >= 8 && kolom[7].isNotEmpty ? kolom[7] : 'Lab PTIK';

                        try {
                          final dosenDoc = await FirebaseFirestore.instance.collection('users').doc(emailDosen).get();
                          final String namaDosen = dosenDoc.exists
                              ? (dosenDoc.data()?['nama'] ?? emailDosen).toString()
                              : emailDosen;

                          await FirebaseFirestore.instance.collection('mata_kuliah').doc(kode).set({
                            'kode_mk': kode,
                            'nama_matkul': nama,
                            'semester': semester,
                            'sks': sks,
                            'email_dosen': emailDosen,
                            'nama_dosen': namaDosen,
                            'hari': hari,
                            'jam': jam,
                            'ruangan': ruangan,
                            'total_pertemuan': 16,
                            'diperbarui_pada': FieldValue.serverTimestamp(),
                          });
                          berhasil++;
                        } catch (_) {}
                      }

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('$berhasil dari ${barisList.length} mata kuliah berhasil diimpor!'),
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

  Future<void> _hapusMatkul(String kode, String nama) async {
    final bool? konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Mata Kuliah', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Hapus mata kuliah $nama ($kode)?'),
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
      await FirebaseFirestore.instance.collection('mata_kuliah').doc(kode).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Mata kuliah $nama berhasil dihapus.'), backgroundColor: Colors.orange),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Panel Atas (Identik posisinya dengan AdminUsersTab)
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
                      onPressed: () => _tampilkanDialogFormMatkul(),
                      icon: const Icon(Icons.library_add_rounded, size: 18),
                      label: const Text('Tambah MK', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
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
                      onPressed: _tampilkanDialogImportCsvMatkul,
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
                  labelText: 'Cari Kode MK, Nama Mata Kuliah, atau Dosen',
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
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['Semua', '1', '2', '3', '4', '5', '6', '7', '8'].map((sem) {
                    final bool selected = _filterSemester == sem;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          sem == 'Semua' ? 'Semua' : 'Sem. $sem',
                          style: TextStyle(
                            fontSize: 12,
                            color: selected ? Colors.white : Colors.black87,
                          ),
                        ),
                        selected: selected,
                        selectedColor: const Color(0xFF1E3A8A),
                        onSelected: (_) => setState(() => _filterSemester = sem),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        // Daftar Mata Kuliah Real-Time
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('mata_kuliah').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final allDocs = snapshot.data?.docs ?? [];
              final filteredDocs = allDocs.where((doc) {
                final d = doc.data() as Map<String, dynamic>;
                final String sem = (d['semester'] ?? '').toString();
                if (_filterSemester != 'Semua' && sem != _filterSemester) return false;

                if (_kataKunciCari.isNotEmpty) {
                  final String kode = (d['kode_mk'] ?? doc.id).toString().toLowerCase();
                  final String nama = (d['nama_matkul'] ?? '').toString().toLowerCase();
                  final String dosen = (d['nama_dosen'] ?? d['email_dosen'] ?? '').toString().toLowerCase();
                  return kode.contains(_kataKunciCari) ||
                      nama.contains(_kataKunciCari) ||
                      dosen.contains(_kataKunciCari);
                }
                return true;
              }).toList();

              if (filteredDocs.isEmpty) {
                return const Center(
                  child: Text('Belum ada data mata kuliah yang sesuai.', style: TextStyle(color: Colors.grey)),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredDocs.length,
                itemBuilder: (context, index) {
                  final doc = filteredDocs[index];
                  final d = doc.data() as Map<String, dynamic>;
                  final String kode = d['kode_mk'] ?? doc.id;
                  final String nama = d['nama_matkul'] ?? '-';
                  final String sem = (d['semester'] ?? '-').toString();
                  final String sks = (d['sks'] ?? 3).toString();
                  final String dosen = d['nama_dosen'] ?? d['email_dosen'] ?? '-';
                  final String jadwal = '${d['hari'] ?? '-'} • ${d['jam'] ?? '-'} (${d['ruangan'] ?? '-'})';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF1E3A8A),
                        child: Text(
                          'S$sem',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      title: Text('$nama ($kode)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      subtitle: Text('Dosen: $dosen • $sks SKS\n$jadwal', style: const TextStyle(fontSize: 11.5)),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit Mata Kuliah',
                            icon: const Icon(Icons.edit_outlined, color: Color(0xFF1E3A8A), size: 20),
                            onPressed: () => _tampilkanDialogFormMatkul(docId: kode, dataLama: d),
                          ),
                          IconButton(
                            tooltip: 'Hapus Mata Kuliah',
                            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                            onPressed: () => _hapusMatkul(kode, nama),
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