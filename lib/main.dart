
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    runApp(MaterialApp(home: Scaffold(body: Padding(padding: const EdgeInsets.all(24),
      child: Center(child: Text('Firebase gagal mulai:\n$e\n\nPastikan google-services.json aplikasi Meja Inventory sudah ada di folder app_src repo.',
        style: const TextStyle(fontSize: 16)))))));
    return;
  }
  try { FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true, cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED); } catch (_) {}
  runApp(const MejaInventoryApp());
}

String get uid => FirebaseAuth.instance.currentUser!.uid;
FirebaseFirestore get db => FirebaseFirestore.instance;
// Sama persis dengan Meja Kasir supaya PIN staff yang sama terbaca
String pinHash(String pin) {
  var h = 5381;
  for (final c in 'mk:$pin'.codeUnits) { h = ((h << 5) + h + c) & 0x7fffffff; }
  return h.toString();
}

const merah = Color(0xFFC61820);

class Staff {
  final String nama;
  final String jabatan; // owner, kasir, inventory, crew
  final String pinHashTersimpan;
  final String cabang;
  const Staff(this.nama, this.jabatan, this.pinHashTersimpan, this.cabang);
}

// Role di Meja Kasir -> jabatan di Meja Inventory
String jabatanDariRole(String role) => switch (role) {
      'Owner' => 'owner',
      'Inventory' => 'inventory',
      'Crew Outlet' => 'crew',
      _ => 'kasir',
    };

String labelJabatan(String j) => switch (j) {
      'owner' => 'Owner',
      'kasir' => 'Kasir',
      'inventory' => 'Inventory',
      _ => 'Crew Outlet',
    };

class MejaInventoryApp extends StatelessWidget {
  const MejaInventoryApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meja Inventory',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: merah),
        useMaterial3: true,
        textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 16)),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        initialData: FirebaseAuth.instance.currentUser,
        builder: (c, s) => s.data != null ? const PilihStaffPage() : const LoginTokoPage(),
      ),
    );
  }
}

class LoginTokoPage extends StatefulWidget {
  const LoginTokoPage({super.key});
  @override
  State<LoginTokoPage> createState() => _LoginTokoPageState();
}

class _LoginTokoPageState extends State<LoginTokoPage> {
  final user = TextEditingController();
  final pass = TextEditingController();
  String? error;

  bool loading = false;
  Future<void> masuk() async {
    if (user.text.trim().isEmpty || pass.text.isEmpty) {
      setState(() => error = 'Isi username dan password akun toko');
      return;
    }
    setState(() { loading = true; error = null; });
    try {
      // Akun toko yang sama dengan Meja Kasir
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: '${user.text.trim().toLowerCase()}@mejakasir.app',
        password: pass.text);
      // layar berikutnya diatur authStateChanges di MejaInventoryApp
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.code == 'invalid-credential' || e.code == 'wrong-password' || e.code == 'user-not-found'
          ? 'Username atau password salah. Pakai akun toko yang sama seperti login Meja Kasir.'
          : (e.message ?? e.code));
    } catch (e) {
      setState(() => error = '$e');
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 92, height: 92,
                  decoration: BoxDecoration(color: merah, borderRadius: BorderRadius.circular(24)),
                  child: const Icon(Icons.inventory_2, color: Colors.white, size: 52),
                ),
                const SizedBox(height: 16),
                const Text('Meja Inventory', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                const Text('Login dengan akun toko yang sama\nseperti Meja Kasir', textAlign: TextAlign.center),
                const SizedBox(height: 24),
                TextField(controller: user, decoration: const InputDecoration(labelText: 'Username Akun Toko', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
                if (error != null) Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(error!, style: const TextStyle(color: Colors.red)),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity, height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: merah),
                    onPressed: loading ? null : masuk,
                    child: Text(loading ? 'Memproses...' : 'Masuk', style: const TextStyle(fontSize: 18)),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Belum punya akun toko? Buat dulu lewat aplikasi Meja Kasir,\nlalu login di sini dengan username dan password yang sama.',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PilihStaffPage extends StatelessWidget {
  const PilihStaffPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Siapa yang bertugas?'), backgroundColor: merah, foregroundColor: Colors.white,
        actions: [IconButton(tooltip: 'Logout akun toko', icon: const Icon(Icons.logout),
          onPressed: () => FirebaseAuth.instance.signOut())]),
      body: StreamBuilder<QuerySnapshot>(
        stream: db.collection('staff').where('ownerId', isEqualTo: uid).snapshots(),
        builder: (c, s) {
          if (s.hasError) return Center(child: Padding(padding: const EdgeInsets.all(24),
            child: Text('Gagal memuat pengguna:\n${s.error}', textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red, fontSize: 16))));
          if (!s.hasData) return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(), SizedBox(height: 16),
            Text('Memuat pengguna...\nKalau lebih dari 10 detik, cek internet lalu tutup dan buka lagi aplikasinya.',
              textAlign: TextAlign.center),
          ]));
          final docs = s.data!.docs.where((d) => (d.data() as Map)['aktif'] != false).toList();
          if (docs.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(24),
            child: Text('Belum ada pengguna di akun toko ini.\nTambahkan dulu lewat Meja Kasir panel Pengguna.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 16))));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Pilih nama, lalu masukkan PIN', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              for (final d in docs) _kartu(context, d),
            ],
          );
        }),
    );
  }
  Widget _kartu(BuildContext context, QueryDocumentSnapshot d) {
    final mm = d.data() as Map;
    final jabatan = jabatanDariRole('${mm['role'] ?? 'Kasir'}');
    final staff = Staff('${mm['nama'] ?? '-'}', jabatan, '${mm['pinHash'] ?? ''}',
        jabatan == 'owner' ? 'Semua Cabang' : 'Cabang Utama');
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: merah,
            child: Text(staff.nama.isEmpty ? '?' : staff.nama[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
        title: Text(staff.nama, style: const TextStyle(fontSize: 18)),
        subtitle: Text('${labelJabatan(staff.jabatan)} · ${staff.cabang}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PinPage(staff: staff))),
      ),
    );
  }
}

class PinPage extends StatefulWidget {
  final Staff staff;
  const PinPage({super.key, required this.staff});
  @override
  State<PinPage> createState() => _PinPageState();
}

class _PinPageState extends State<PinPage> {
  String pin = '';
  int salah = 0;
  int get panjang => widget.staff.jabatan == 'owner' ? 6 : 4;

  void tekan(String angka) {
    if (pin.length >= panjang) return;
    setState(() => pin += angka);
    if (pin.length == panjang) {
      if (pinHash(pin) == widget.staff.pinHashTersimpan) {
        if (widget.staff.jabatan == 'kasir') {
          showDialog(context: context, builder: (_) => AlertDialog(
            title: const Text('Jabatan Kasir'),
            content: const Text('Kasir masuk lewat APK Meja Kasir. APK Inventory untuk Owner, Inventory, dan Crew Outlet.'),
            actions: [TextButton(onPressed: () { Navigator.pop(context); Navigator.pop(context); }, child: const Text('Mengerti'))],
          ));
        } else {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomePage(staff: widget.staff)));
        }
      } else {
        salah++;
        setState(() => pin = '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PIN salah ($salah kali)')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('PIN ${widget.staff.nama}'), backgroundColor: merah, foregroundColor: Colors.white),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(labelJabatan(widget.staff.jabatan), style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(panjang, (i) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              width: 22, height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < pin.length ? merah : Colors.black12,
              ),
            )),
          ),
          const SizedBox(height: 28),
          for (final baris in [['1','2','3'],['4','5','6'],['7','8','9'],['','0','<']])
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: baris.map((a) => Padding(
                padding: const EdgeInsets.all(6),
                child: SizedBox(
                  width: 82, height: 64,
                  child: a.isEmpty ? const SizedBox() : OutlinedButton(
                    onPressed: () => a == '<'
                        ? setState(() => pin = pin.isEmpty ? '' : pin.substring(0, pin.length - 1))
                        : tekan(a),
                    child: Text(a, style: const TextStyle(fontSize: 24)),
                  ),
                ),
              )).toList(),
            ),
        ],
      ),
    );
  }
}


// ---------- Data contoh grafik (tahap berikutnya dari Firestore) ----------
class Irisan {
  final String label; final double nilai; final Color warna;
  const Irisan(this.label, this.nilai, this.warna);
}

const statusStok = <Irisan>[
  Irisan('Aman', 11, Color(0xFF2E9E5B)),
  Irisan('Menipis', 1, Color(0xFFF2B705)),
  Irisan('Kritis', 3, Color(0xFFE5484D)),
  Irisan('Habis', 1, Color(0xFF7A1F22)),
  Irisan('Tidak Terbatas', 1, Color(0xFF5B8DEF)),
];

const nilaiKategori = <Irisan>[
  Irisan('Bahan Minuman', 42, Color(0xFFC61820)),
  Irisan('Kemasan', 26, Color(0xFFF27805)),
  Irisan('Bahan Makanan', 18, Color(0xFF2E9E5B)),
  Irisan('Bahan Segar', 9, Color(0xFF5B8DEF)),
  Irisan('Produk Jadi', 5, Color(0xFF8E44AD)),
];

// mutasi per item: [masuk, keluar] per bulan Jan..Des contoh 12 bulan
const mutasiContoh = <String, Map<String, dynamic>>{
  'Gula Pasir (kg)': {'satuan': 'kg', 'data': [[40,36],[45,40],[50,47],[42,44],[55,50],[60,56],[58,54],[62,60],[57,55],[65,61],[70,66],[50,48]]},
  'Teh Racik (liter)': {'satuan': 'liter', 'data': [[320,300],[340,325],[380,360],[350,345],[420,400],[460,445],[440,430],[480,462],[450,438],[500,482],[540,520],[400,385]]},
  'Es Kristal (kg)': {'satuan': 'kg', 'data': [[180,172],[190,185],[210,202],[195,190],[235,226],[260,252],[248,240],[270,261],[255,247],[282,274],[305,296],[225,218]]},
  'Cup 22oz (pcs)': {'satuan': 'pcs', 'data': [[1200,1140],[1250,1205],[1400,1340],[1300,1260],[1550,1490],[1700,1645],[1625,1580],[1775,1710],[1675,1620],[1850,1790],[2000,1930],[1500,1445]]},
  'Semua Item (Rp ribu)': {'satuan': 'Rp ribu', 'data': [[4200,3900],[4500,4200],[5000,4700],[4600,4450],[5400,5050],[5900,5550],[5650,5350],[6150,5850],[5800,5500],[6400,6100],[6900,6550],[5100,4850]]},
};
const namaBulan = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];

class Donut extends StatelessWidget {
  final String judul; final List<Irisan> data; final String tengah;
  const Donut({super.key, required this.judul, required this.data, required this.tengah});
  @override
  Widget build(BuildContext context) {
    final total = data.fold<double>(0, (a, b) => a + b.nilai);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 150, height: 150,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(size: const Size(150, 150), painter: _DonutPainter(data)),
                      Text(tengah, textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final d in data)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(children: [
                            Container(width: 14, height: 14, color: d.warna),
                            const SizedBox(width: 8),
                            Expanded(child: Text(d.label)),
                            Text('${d.nilai.toStringAsFixed(0)} · ${(d.nilai / total * 100).toStringAsFixed(1).replaceAll('.', ',')}%'),
                          ]),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<Irisan> data;
  _DonutPainter(this.data);
  @override
  void paint(Canvas canvas, Size size) {
    final total = data.fold<double>(0, (a, b) => a + b.nilai);
    final rect = Offset.zero & size;
    var mulai = -1.5708;
    for (final d in data) {
      final sapu = d.nilai / total * 6.28318;
      final cat = Paint()
        ..color = d.warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = 34;
      canvas.drawArc(rect.deflate(18), mulai, sapu - 0.03, false, cat);
      mulai += sapu;
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class GrafikBatangMutasi extends StatefulWidget {
  const GrafikBatangMutasi({super.key});
  @override
  State<GrafikBatangMutasi> createState() => _GrafikBatangMutasiState();
}

class _GrafikBatangMutasiState extends State<GrafikBatangMutasi> {
  String item = 'Gula Pasir (kg)';
  int bulan = 6; // filter tanggal cepat: 3 / 6 / 12 bulan terakhir

  @override
  Widget build(BuildContext context) {
    final semua = (mutasiContoh[item]!['data'] as List).cast<List<int>>();
    final data = semua.sublist(12 - bulan);
    final label = namaBulan.sublist(12 - bulan);
    final satuan = mutasiContoh[item]!['satuan'] as String;
    final maks = data.expand((e) => e).reduce((a, b) => a > b ? a : b).toDouble();
    final totalMasuk = data.fold<int>(0, (a, b) => a + b[0]);
    final totalKeluar = data.fold<int>(0, (a, b) => a + b[1]);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mutasi Barang per Bulan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: item,
              decoration: const InputDecoration(labelText: 'Filter Item', border: OutlineInputBorder()),
              items: mutasiContoh.keys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
              onChanged: (v) => setState(() => item = v!),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final b in [3, 6, 12])
                  ChoiceChip(
                    label: Text('$b Bulan Terakhir'),
                    selected: bulan == b,
                    onSelected: (_) => setState(() => bulan = b),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Row(children: [
              Icon(Icons.square, color: Color(0xFF2E9E5B), size: 16), SizedBox(width: 4), Text('Masuk'),
              SizedBox(width: 16),
              Icon(Icons.square, color: Color(0xFFE5484D), size: 16), SizedBox(width: 4), Text('Keluar'),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              height: 220,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < data.length; i++)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _batang(data[i][0] / maks, const Color(0xFF2E9E5B), data[i][0]),
                              const SizedBox(width: 3),
                              _batang(data[i][1] / maks, const Color(0xFFE5484D), data[i][1]),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(label[i], style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 28),
            Text('Total masuk $totalMasuk $satuan · Total keluar $totalKeluar $satuan · '
                'Selisih ${totalMasuk - totalKeluar} $satuan · '
                'Rata-rata keluar ${(totalKeluar / bulan).toStringAsFixed(1).replaceAll('.', ',')} $satuan/bulan'),
          ],
        ),
      ),
    );
  }

  Widget _batang(double rasio, Color warna, int nilai) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text('$nilai', style: const TextStyle(fontSize: 10)),
        const SizedBox(height: 2),
        AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          width: 16,
          height: 150 * rasio,
          decoration: BoxDecoration(color: warna, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
        ),
      ],
    );
  }
}



// ---------- Tahap Inventory ----------
class ItemStok {
  final String nama, kategori, satuan, supplier;
  double stok;
  final double stokMin, pakaiPerHari, hargaModal, hargaJual;
  final int hariDatang;
  final bool takTerbatas;
  ItemStok(this.nama, this.kategori, this.stok, this.satuan, this.stokMin,
      this.pakaiPerHari, this.hariDatang, this.hargaModal, this.hargaJual, this.supplier,
      {this.takTerbatas = false});
  double get rop => pakaiPerHari * hariDatang + stokMin;
  String get status {
    if (takTerbatas) return 'Tidak Terbatas';
    if (stok <= 0) return 'Habis';
    if (stok <= rop) return 'Kritis';
    if (stok <= rop * 1.5) return 'Menipis';
    return 'Aman';
  }
  double get profit => hargaJual - hargaModal;
  double get margin => hargaJual == 0 ? 0 : profit / hargaJual * 100;
  double get rekomendasiOrder {
    final target = pakaiPerHari * (hariDatang + 7) + stokMin; // aman 7 hari setelah datang
    final kurang = target - stok;
    return kurang > 0 ? kurang.ceilToDouble() : 0;
  }
}

final daftarItem = <ItemStok>[
  ItemStok('Es Teh 22oz', 'Produk Jadi', 0, 'cup', 0, 85, 0, 2800, 5000, 'Produksi sendiri', takTerbatas: true),
  ItemStok('Cireng Rujak', 'Produk Jadi', 120, 'pcs', 40, 55, 1, 1800, 5000, 'Produksi sendiri'),
  ItemStok('Teh Racik', 'Bahan Minuman', 18, 'liter', 10, 13, 1, 6500, 0, 'Dapur sendiri'),
  ItemStok('Gula Pasir', 'Bahan Minuman', 12, 'kg', 10, 1.7, 2, 16500, 0, 'Toko Bahan Kue Sinar'),
  ItemStok('Biang Teh', 'Bahan Minuman', 0.8, 'kg', 0.5, 0.17, 3, 85000, 0, 'Agen Teh Jaya'),
  ItemStok('Es Kristal', 'Bahan Segar', 25, 'kg', 20, 9, 1, 1400, 0, 'Depo Es Segar'),
  ItemStok('Cup 22oz + Tutup', 'Kemasan', 450, 'pcs', 300, 85, 3, 650, 0, 'Plastik Makmur'),
  ItemStok('Sedotan', 'Kemasan', 900, 'pcs', 300, 85, 3, 120, 0, 'Plastik Makmur'),
  ItemStok('Kresek Gelas Satuan', 'Kemasan', 200, 'pcs', 150, 40, 3, 180, 0, 'Plastik Makmur'),
  ItemStok('Kresek Ukuran 18', 'Kemasan', 90, 'pcs', 100, 25, 3, 350, 0, 'Plastik Makmur'),
  ItemStok('Kresek Ukuran 24', 'Kemasan', 60, 'pcs', 50, 8, 3, 550, 0, 'Plastik Makmur'),
  ItemStok('Tepung Tapioka', 'Bahan Makanan', 15, 'kg', 8, 2.2, 2, 12000, 0, 'Toko Bahan Kue Sinar'),
  ItemStok('Bumbu Rujak', 'Bahan Makanan', 3, 'kg', 2, 0.6, 2, 45000, 0, 'Pasar Tradisional'),
  ItemStok('Minyak Goreng', 'Bahan Makanan', 8, 'liter', 6, 1.5, 2, 17500, 0, 'Toko Bahan Kue Sinar'),
  ItemStok('Bawang Putih', 'Bahan Segar', 2, 'kg', 1.5, 0.4, 1, 38000, 0, 'Pasar Tradisional'),
  ItemStok('Cabai Rawit', 'Bahan Segar', 0, 'kg', 1, 0.35, 1, 60000, 0, 'Pasar Tradisional'),
  ItemStok('Garam', 'Bahan Makanan', 4, 'kg', 1, 0.08, 3, 9000, 0, 'Toko Bahan Kue Sinar'),
];

String rp(double v) {
  final s = v.round().abs().toString();
  final b = StringBuffer(v < 0 ? '-Rp' : 'Rp');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

String angka(double v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

Color warnaStatus(String s) => switch (s) {
      'Aman' => const Color(0xFF2E9E5B),
      'Menipis' => const Color(0xFFF2B705),
      'Kritis' => const Color(0xFFE5484D),
      'Habis' => const Color(0xFF7A1F22),
      _ => const Color(0xFF5B8DEF),
    };

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});
  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  String cari = '';
  String kategori = 'Semua';
  String status = 'Semua';

  List<ItemStok> get tampil => itemsGlobal.where((it) {
        final cocokCari = it.nama.toLowerCase().contains(cari.toLowerCase());
        final cocokKat = kategori == 'Semua' || it.kategori == kategori;
        final cocokStatus = status == 'Semua' || it.status == status;
        return cocokCari && cocokKat && cocokStatus;
      }).toList();


  void formBarang({ItemStok? lama}) {
    final nama=TextEditingController(text:lama?.nama??'');
    final kategoriC=TextEditingController(text:lama?.kategori??'Bahan Makanan');
    final satuan=TextEditingController(text:lama?.satuan??'pcs');
    final stok=TextEditingController(text:lama==null?'':angka(lama.stok));
    final stokMin=TextEditingController(text:lama==null?'':angka(lama.stokMin));
    final pakai=TextEditingController(text:lama==null?'':angka(lama.pakaiPerHari));
    final hari=TextEditingController(text:lama==null?'1':'${lama.hariDatang}');
    final modal=TextEditingController(text:lama==null?'':'${lama.hargaModal.round()}');
    final jual=TextEditingController(text:lama==null?'':'${lama.hargaJual.round()}');
    final supplier=TextEditingController(text:lama?.supplier??'');
    Widget f(TextEditingController c,String label,{bool angkaSaja=false})=>Padding(
      padding:const EdgeInsets.only(bottom:10),
      child:TextField(controller:c,keyboardType:angkaSaja?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,
        decoration:InputDecoration(labelText:label,border:const OutlineInputBorder(),isDense:true)));
    showDialog(context:context,builder:(_)=>AlertDialog(
      title:Text(lama==null?'Tambah Barang Manual':'Edit Barang'),
      content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        f(nama,'Nama barang *'),f(kategoriC,'Kategori'),f(satuan,'Satuan (kg, liter, pcs, cup)'),
        f(stok,'Stok awal',angkaSaja:true),f(stokMin,'Stok minimum',angkaSaja:true),
        f(pakai,'Pemakaian rata-rata per hari',angkaSaja:true),f(hari,'Estimasi barang datang (hari)',angkaSaja:true),
        f(modal,'Harga modal per satuan (Rp)',angkaSaja:true),f(jual,'Harga jual (Rp, kosongkan jika bahan)',angkaSaja:true),
        f(supplier,'Supplier'),
      ]))),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Batal')),
        FilledButton(onPressed:(){
          if(nama.text.trim().isEmpty)return;
          final baru=ItemStok(nama.text.trim(),kategoriC.text.trim().isEmpty?'Lainnya':kategoriC.text.trim(),
            parseAngka(stok.text),satuan.text.trim().isEmpty?'pcs':satuan.text.trim(),parseAngka(stokMin.text),
            parseAngka(pakai.text),int.tryParse(hari.text.trim())??1,parseAngka(modal.text),parseAngka(jual.text),
            supplier.text.trim().isEmpty?'-':supplier.text.trim());
          setState((){
            if(lama==null){itemsGlobal.add(baru);
              mutasiGlobal.insert(0,{'tgl':'Baru saja','item':baru.nama,'jenis':'Masuk','qty':'+${angka(baru.stok)} ${baru.satuan}','akhir':'${angka(baru.stok)} ${baru.satuan}','ket':'Input barang manual'});
            } else {final i=itemsGlobal.indexOf(lama); if(i>=0)itemsGlobal[i]=baru;}
          });
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(lama==null?'Barang ${baru.nama} ditambahkan':'Barang ${baru.nama} diperbarui')));
        },child:Text(lama==null?'Simpan Barang':'Simpan Perubahan')),
      ]));
  }

  void detail(ItemStok it) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(it.nama),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Kategori: ${it.kategori}'),
              Text('Supplier: ${it.supplier}'),
              const Divider(),
              Text('Stok sekarang: ${it.takTerbatas ? 'Tidak terbatas' : '${angka(it.stok)} ${it.satuan}'}'),
              Text('Pemakaian rata-rata: ${angka(it.pakaiPerHari)} ${it.satuan}/hari'),
              Text('Estimasi barang datang: ${it.hariDatang} hari'),
              Text('Stok minimum: ${angka(it.stokMin)} ${it.satuan}'),
              Text('Titik pesan ulang: ${angka(it.rop)} ${it.satuan}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('Status: ${it.status}',
                  style: TextStyle(fontWeight: FontWeight.bold, color: warnaStatus(it.status))),
              const Divider(),
              Text('Harga modal: ${rp(it.hargaModal)}'),
              if (it.hargaJual > 0)
                Text('Harga jual: ${rp(it.hargaJual)} · Profit ${rp(it.profit)} · Margin ${it.margin.toStringAsFixed(1).replaceAll('.', ',')}%'),
              const SizedBox(height: 8),
              if (!it.takTerbatas)
                Text('Rekomendasi order minimal aman: ${angka(it.rekomendasiOrder)} ${it.satuan}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
          TextButton(onPressed: () { Navigator.pop(context); formBarang(lama: it); }, child: const Text('Edit Barang')),
          if (!it.takTerbatas && it.rekomendasiOrder > 0)
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${it.nama} masuk Daftar Belanja: ${angka(it.rekomendasiOrder)} ${it.satuan} ke ${it.supplier}')),
                );
              },
              child: const Text('Masuk Daftar Belanja'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kategoris = ['Semua', ...{for (final it in itemsGlobal) it.kategori}];
    final statuses = ['Semua', 'Aman', 'Menipis', 'Kritis', 'Habis', 'Tidak Terbatas'];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(children: [
            Expanded(child: Text('${itemsGlobal.length} barang terdaftar', style: const TextStyle(fontWeight: FontWeight.bold))),
            FilledButton.icon(onPressed: () => formBarang(), icon: const Icon(Icons.add), label: const Text('Tambah Barang')),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Cari item...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (v) => setState(() => cari = v),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final k in kategoris)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(label: Text(k), selected: kategori == k,
                      onSelected: (_) => setState(() => kategori = k)),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final s in statuses)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(label: Text(s), selected: status == s,
                      onSelected: (_) => setState(() => status = s)),
                ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: 980,
              child: Column(
                children: [
                  Container(
                    color: const Color(0xFF8B0E14),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: const Row(children: [
                      SizedBox(width: 210, child: Text('Item', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                      SizedBox(width: 140, child: Text('Kategori', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                      SizedBox(width: 110, child: Text('Stok', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                      SizedBox(width: 120, child: Text('Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                      SizedBox(width: 130, child: Text('Harga Modal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                      SizedBox(width: 110, child: Text('Harga Jual', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                      SizedBox(width: 160, child: Text('Profit · Margin', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                    ]),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: tampil.length,
                      itemBuilder: (context, i) {
                        final it = tampil[i];
                        return InkWell(
                          onTap: () => detail(it),
                          child: Container(
                            color: i.isEven ? Colors.white : const Color(0xFFFFF4F4),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                            child: Row(children: [
                              SizedBox(width: 210, child: Text(it.nama, style: const TextStyle(fontWeight: FontWeight.bold))),
                              SizedBox(width: 140, child: Text(it.kategori)),
                              SizedBox(width: 110, child: Text(it.takTerbatas ? '∞' : '${angka(it.stok)} ${it.satuan}')),
                              SizedBox(
                                width: 120,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                        color: warnaStatus(it.status), borderRadius: BorderRadius.circular(20)),
                                    child: Text(it.status, style: const TextStyle(color: Colors.white, fontSize: 12)),
                                  ),
                                ),
                              ),
                              SizedBox(width: 130, child: Text(rp(it.hargaModal))),
                              SizedBox(width: 110, child: Text(it.hargaJual > 0 ? rp(it.hargaJual) : '-')),
                              SizedBox(
                                width: 160,
                                child: Text(it.hargaJual > 0
                                    ? '${rp(it.profit)} · ${it.margin.toStringAsFixed(1).replaceAll('.', ',')}%'
                                    : '-'),
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}


// ---------- Data bersama antar panel (tahap berikutnya Firestore) ----------
final itemsGlobal = List<ItemStok>.from(daftarItem);
final belanjaGlobal = <String>[];
class BahanResep {
  String item; double qty; // qty dalam satuan stok item tsb
  BahanResep(this.item, this.qty);
}
class Resep {
  String nama;      // harus sama dengan nama item hasil di Inventory
  String jenis;     // Per Produk / Per Batch
  double hasilQty;  // hasil 1x produksi, dalam satuan stok item hasil
  List<BahanResep> bahan;
  Resep(this.nama, this.jenis, this.hasilQty, this.bahan);
}
final resepGlobal = <Resep>[
  Resep('Es Teh 22oz','Per Produk',1,[
    BahanResep('Teh Racik',0.3), BahanResep('Es Kristal',0.12),
    BahanResep('Cup 22oz + Tutup',1), BahanResep('Sedotan',1)]),
  Resep('Cireng Rujak','Per Produk',1,[
    BahanResep('Tepung Tapioka',0.04), BahanResep('Bumbu Rujak',0.015),
    BahanResep('Minyak Goreng',0.02)]),
  Resep('Teh Racik','Per Batch',20,[
    BahanResep('Gula Pasir',2.5), BahanResep('Biang Teh',0.25),
    BahanResep('Air',20)]),
];
ItemStok? itemDariNama(String nama){
  for(final it in itemsGlobal) if(it.nama==nama) return it;
  return null;
}
final mutasiGlobal = <Map<String,String>>[
  {'tgl':'24 Des 2026 19:12','item':'Es Teh 22oz','jenis':'Keluar','qty':'-85 cup','akhir':'-','ket':'Penjualan Meja Kasir'},
  {'tgl':'24 Des 2026 18:40','item':'Teh Racik','jenis':'Produksi','qty':'+20 liter','akhir':'18 liter','ket':'Produksi 1 batch'},
  {'tgl':'24 Des 2026 18:40','item':'Gula Pasir','jenis':'Produksi','qty':'-2,5 kg','akhir':'12 kg','ket':'Bahan batch Teh Racik'},
  {'tgl':'24 Des 2026 17:05','item':'Cup 22oz + Tutup','jenis':'Keluar','qty':'-85 pcs','akhir':'450 pcs','ket':'Kemasan penjualan'},
  {'tgl':'24 Des 2026 15:30','item':'Gula Pasir','jenis':'Masuk','qty':'+5 kg','akhir':'14,5 kg','ket':'Penerimaan belanja kasir'},
  {'tgl':'24 Des 2026 10:15','item':'Es Kristal','jenis':'Masuk','qty':'+20 kg','akhir':'25 kg','ket':'Order supplier Depo Es Segar'},
  {'tgl':'23 Des 2026 21:00','item':'Cabai Rawit','jenis':'Penyesuaian','qty':'-0,2 kg','akhir':'0 kg','ket':'Rusak / busuk'},
];
final poinKemasanGlobal = <Map<String,dynamic>>[
  {'minCup':1,'kemasan':'Kresek Gelas Satuan','qty':1,'poin':1},
  {'minCup':2,'kemasan':'Kresek Ukuran 18','qty':1,'poin':2},
  {'minCup':5,'kemasan':'Kresek Ukuran 24','qty':1,'poin':5},
];
final belanjaKasirGlobal = <Map<String,String>>[
  {'item':'Gula Pasir','qty':'5 kg','harga':'Rp82.500','toko':'Warung sebelah','kasir':'Budi (Kasir)','status':'Menunggu diterima inventory'},
];
double parseAngka(String s)=>double.tryParse(s.trim().replaceAll('.','').replaceAll(',','.'))??0;

final penerimaanGlobal = <Map<String, String>>[
  {'judul': 'Belanja kasir: Gula Pasir 5 kg', 'dari': 'Budi (Kasir) · Cabang A', 'status': 'Menunggu diterima'},
  {'judul': 'Belanja kasir: Es Kristal 10 kg', 'dari': 'Budi (Kasir) · Cabang A', 'status': 'Menunggu diterima'},
];

Widget kartuJudul(String judul, String isi, IconData ikon) => Card(
      child: ListTile(
        leading: Icon(ikon, color: merah, size: 32),
        title: Text(judul, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(isi),
      ),
    );

// ---------- Resep & Produksi ----------
class ResepPage extends StatefulWidget {
  const ResepPage({super.key});
  @override
  State<ResepPage> createState() => _ResepPageState();
}

class _ResepPageState extends State<ResepPage> {
  String fmt(double v)=>angka(v);

  void formResep([Resep? lama]) {
    String nama = lama?.nama ?? itemsGlobal.first.nama;
    String jenis = lama?.jenis ?? 'Per Produk';
    final hasil = TextEditingController(text: lama==null?'1':fmt(lama.hasilQty));
    // baris bahan: [nama item, controller qty]
    final baris = <List<dynamic>>[
      for(final b in lama?.bahan ?? <BahanResep>[])
        [b.item, TextEditingController(text: fmt(b.qty))],
    ];
    if(baris.isEmpty) baris.add([itemsGlobal.first.nama, TextEditingController()]);
    showDialog(context:context,builder:(_)=>StatefulBuilder(builder:(context,setDlg)=>AlertDialog(
      title:Text(lama==null?'Tambah Resep':'Edit Resep ${lama.nama}'),
      content:SizedBox(width:520,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,
        crossAxisAlignment:CrossAxisAlignment.start,children:[
        DropdownButtonFormField<String>(value:nama,isExpanded:true,
          decoration:const InputDecoration(labelText:'Produk hasil (dari Inventory)',border:OutlineInputBorder(),isDense:true),
          items:itemsGlobal.map((e)=>DropdownMenuItem(value:e.nama,child:Text(e.nama))).toList(),
          onChanged:(v)=>setDlg(()=>nama=v!)),
        const SizedBox(height:10),
        Row(children:[
          Expanded(child:DropdownButtonFormField<String>(value:jenis,isExpanded:true,
            decoration:const InputDecoration(labelText:'Jenis resep',border:OutlineInputBorder(),isDense:true),
            items:['Per Produk','Per Batch'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),
            onChanged:(v)=>setDlg(()=>jenis=v!))),
          const SizedBox(width:10),
          Expanded(child:TextField(controller:hasil,keyboardType:TextInputType.number,
            decoration:InputDecoration(labelText:'Hasil 1x produksi (${itemDariNama(nama)?.satuan??''})',
              border:const OutlineInputBorder(),isDense:true))),
        ]),
        const SizedBox(height:14),
        const Text('Bahan yang dibutuhkan',style:TextStyle(fontWeight:FontWeight.bold)),
        const Text('Qty dalam satuan stok bahan. Contoh gula 2,5 kg, biang 0,25 kg.',
          style:TextStyle(color:Colors.black54,fontSize:13)),
        const SizedBox(height:8),
        for(int i=0;i<baris.length;i++) Padding(padding:const EdgeInsets.only(bottom:8),child:Row(children:[
          Expanded(flex:3,child:DropdownButtonFormField<String>(value:baris[i][0] as String,isExpanded:true,
            decoration:const InputDecoration(labelText:'Bahan',border:OutlineInputBorder(),isDense:true),
            items:itemsGlobal.map((e)=>DropdownMenuItem(value:e.nama,child:Text(e.nama))).toList(),
            onChanged:(v)=>setDlg(()=>baris[i][0]=v!))),
          const SizedBox(width:8),
          Expanded(flex:2,child:TextField(controller:baris[i][1] as TextEditingController,
            keyboardType:TextInputType.number,
            decoration:InputDecoration(labelText:'Qty (${itemDariNama(baris[i][0] as String)?.satuan??''})',
              border:const OutlineInputBorder(),isDense:true))),
          IconButton(icon:const Icon(Icons.delete_outline),tooltip:'Hapus bahan',
            onPressed:baris.length<=1?null:()=>setDlg(()=>baris.removeAt(i))),
        ])),
        OutlinedButton.icon(onPressed:()=>setDlg(()=>baris.add([itemsGlobal.first.nama,TextEditingController()])),
          icon:const Icon(Icons.add),label:const Text('Tambah Bahan')),
      ]))),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Batal')),
        FilledButton(onPressed:(){
          final bahan=<BahanResep>[];
          for(final b in baris){
            final q=parseAngka((b[1] as TextEditingController).text);
            if(q>0 && b[0]!=nama) bahan.add(BahanResep(b[0] as String,q));
          }
          final h=parseAngka(hasil.text);
          if(bahan.isEmpty||h<=0){
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content:Text('Isi hasil produksi dan minimal 1 bahan dengan qty lebih dari 0')));
            return;
          }
          setState((){
            if(lama==null){ resepGlobal.add(Resep(nama,jenis,h,bahan)); }
            else { lama.nama=nama; lama.jenis=jenis; lama.hasilQty=h; lama.bahan=bahan; }
          });
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:Text('Resep $nama ${lama==null?'ditambahkan':'diperbarui'}')));
        },child:Text(lama==null?'Simpan Resep':'Simpan Perubahan')),
      ])));
  }

  void formProduksi(Resep r){
    final jumlah=TextEditingController(text:'1');
    showDialog(context:context,builder:(_)=>StatefulBuilder(builder:(context,setDlg){
      final kali=parseAngka(jumlah.text);
      final kurang=<String>[];
      for(final b in r.bahan){
        final it=itemDariNama(b.item);
        if(it!=null && !it.takTerbatas && it.stok < b.qty*kali)
          kurang.add('${b.item}: butuh ${fmt(b.qty*kali)} ${it.satuan}, stok ${fmt(it.stok)} ${it.satuan}');
      }
      final hasilItem=itemDariNama(r.nama);
      return AlertDialog(
        title:Text('Produksi ${r.nama}'),
        content:SizedBox(width:460,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,
          crossAxisAlignment:CrossAxisAlignment.start,children:[
          TextField(controller:jumlah,keyboardType:TextInputType.number,
            onChanged:(_)=>setDlg((){}),
            decoration:InputDecoration(labelText:r.jenis=='Per Batch'?'Jumlah batch':'Jumlah produksi',
              border:const OutlineInputBorder(),isDense:true)),
          const SizedBox(height:12),
          Text('Hasil: +${fmt(r.hasilQty*kali)} ${hasilItem?.satuan??''} ${r.nama}',
            style:const TextStyle(fontWeight:FontWeight.bold)),
          const SizedBox(height:8),
          const Text('Bahan yang akan berkurang:',style:TextStyle(fontWeight:FontWeight.bold)),
          for(final b in r.bahan) Builder(builder:(_){
            final it=itemDariNama(b.item);
            final cukup=it==null||it.takTerbatas||it.stok>=b.qty*kali;
            return Text('• ${b.item}: -${fmt(b.qty*kali)} ${it?.satuan??''} '
              '(stok ${it==null?'-':it.takTerbatas?'tak terbatas':fmt(it.stok)})',
              style:TextStyle(color:cukup?Colors.black87:Colors.red));
          }),
          if(kurang.isNotEmpty) Padding(padding:const EdgeInsets.only(top:10),
            child:Text('Stok tidak cukup:\n${kurang.join('\n')}',
              style:const TextStyle(color:Colors.red,fontWeight:FontWeight.bold))),
        ]))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Batal')),
          FilledButton(onPressed:(kali<=0||kurang.isNotEmpty)?null:(){
            setState((){
              for(final b in r.bahan){
                final it=itemDariNama(b.item); if(it==null) continue;
                if(!it.takTerbatas) it.stok-=b.qty*kali;
                mutasiGlobal.insert(0,{'tgl':'Baru saja','item':b.item,'jenis':'Produksi',
                  'qty':'-${fmt(b.qty*kali)} ${it.satuan}',
                  'akhir':it.takTerbatas?'-':'${fmt(it.stok)} ${it.satuan}',
                  'ket':'Bahan produksi ${r.nama} ${fmt(kali)}x'});
              }
              if(hasilItem!=null){
                if(!hasilItem.takTerbatas) hasilItem.stok+=r.hasilQty*kali;
                mutasiGlobal.insert(0,{'tgl':'Baru saja','item':r.nama,'jenis':'Produksi',
                  'qty':'+${fmt(r.hasilQty*kali)} ${hasilItem.satuan}',
                  'akhir':hasilItem.takTerbatas?'-':'${fmt(hasilItem.stok)} ${hasilItem.satuan}',
                  'ket':'Hasil produksi ${fmt(kali)}x'});
              }
            });
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(
              'Produksi ${r.nama} ${fmt(kali)}x selesai, bahan terpotong dan stok hasil bertambah')));
          },child:const Text('Produksi Sekarang')),
        ]);
    }));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children:[
          const Expanded(child:Text('Resep & Produksi',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),
          FilledButton.icon(onPressed:()=>formResep(),icon:const Icon(Icons.add),label:const Text('Tambah Resep')),
        ]),
        const SizedBox(height:12),
        for (final jenis in ['Per Produk','Per Batch']) ...[
          Text('Resep $jenis', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height:8),
          for (final r in resepGlobal.where((e)=>e.jenis==jenis)) Builder(builder:(_){
            final hasilItem=itemDariNama(r.nama);
            final modal=r.bahan.fold<double>(0,(a,b)=>a+b.qty*(itemDariNama(b.item)?.hargaModal??0));
            return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(
              crossAxisAlignment:CrossAxisAlignment.start,children:[
              Row(children:[
                Icon(jenis=='Per Batch'?Icons.factory:Icons.restaurant_menu,color:merah,size:30),
                const SizedBox(width:10),
                Expanded(child:Text(r.nama,style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold))),
                IconButton(icon:const Icon(Icons.edit_outlined),tooltip:'Edit resep',
                  onPressed:()=>formResep(r)),
                IconButton(icon:const Icon(Icons.delete_outline),tooltip:'Hapus resep',
                  onPressed:()=>setState(()=>resepGlobal.remove(r))),
              ]),
              Text('1x produksi = ${fmt(r.hasilQty)} ${hasilItem?.satuan??''} · stok hasil '
                '${hasilItem==null?'-':hasilItem.takTerbatas?'tak terbatas':'${fmt(hasilItem.stok)} ${hasilItem.satuan}'}'
                ' · modal ${rp(modal)}'),
              const SizedBox(height:6),
              for(final b in r.bahan) Text('• ${b.item} ${fmt(b.qty)} ${itemDariNama(b.item)?.satuan??''} '
                '(stok ${itemDariNama(b.item)==null?'-':itemDariNama(b.item)!.takTerbatas?'tak terbatas':fmt(itemDariNama(b.item)!.stok)})'),
              const SizedBox(height:10),
              FilledButton.icon(onPressed:()=>formProduksi(r),icon:const Icon(Icons.factory),
                label:Text(jenis=='Per Batch'?'Produksi Batch':'Produksi')),
            ])));
          }),
          const SizedBox(height:16),
        ],
      ],
    );
  }
}

// ---------- Penerimaan ----------
class PenerimaanPage extends StatefulWidget {
  const PenerimaanPage({super.key});
  @override
  State<PenerimaanPage> createState() => _PenerimaanPageState();
}

class _PenerimaanPageState extends State<PenerimaanPage> {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Penerimaan Barang', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const Text('Belanja kasir masuk sebagai notifikasi. Stok bertambah setelah pemegang inventory menerima manual di sini.'),
        const SizedBox(height: 12),
        if (penerimaanGlobal.isEmpty) const Text('Tidak ada penerimaan menunggu.'),
        for (var i = 0; i < penerimaanGlobal.length; i++)
          Card(
            child: ListTile(
              leading: const Icon(Icons.notifications_active, color: merah, size: 32),
              title: Text(penerimaanGlobal[i]['judul']!, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${penerimaanGlobal[i]['dari']}\n${penerimaanGlobal[i]['status']}'),
              isThreeLine: true,
              trailing: penerimaanGlobal[i]['status'] == 'Menunggu diterima'
                  ? FilledButton(
                      onPressed: () => setState(() => penerimaanGlobal[i]['status'] = 'Diterima · stok bertambah'),
                      child: const Text('Terima'),
                    )
                  : const Icon(Icons.check_circle, color: Color(0xFF2E9E5B)),
            ),
          ),
      ],
    );
  }
}

// ---------- Daftar Belanja ----------
class BelanjaPage extends StatefulWidget {
  const BelanjaPage({super.key});
  @override
  State<BelanjaPage> createState() => _BelanjaPageState();
}

class _BelanjaPageState extends State<BelanjaPage> {
  void pesanWA(String supplier) {
    final items = itemsGlobal.where((it) => it.supplier == supplier && it.rekomendasiOrder > 0).toList();
    final teks = StringBuffer('Halo $supplier, saya mau order:\n');
    for (final it in items) {
      teks.writeln('- ${it.nama}: ${angka(it.rekomendasiOrder)} ${it.satuan}');
    }
    teks.write('Mohon info total dan estimasi datangnya. Terima kasih.');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Pesan WhatsApp ke $supplier'),
        content: SelectableText(teks.toString()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Tahap berikutnya tombol ini membuka WhatsApp supplier')));
            },
            child: const Text('Kirim via WhatsApp'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final perlu = itemsGlobal.where((it) => !it.takTerbatas && it.rekomendasiOrder > 0).toList();
    final suppliers = {for (final it in perlu) it.supplier};
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Daftar Belanja', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const Text('Otomatis dari item Kritis, Menipis, dan Habis, dikelompokkan per supplier.'),
        const SizedBox(height: 12),
        if (belanjaGlobal.isNotEmpty) ...[
          const Text('Ditambahkan manual dari Inventory:', style: TextStyle(fontWeight: FontWeight.bold)),
          for (final b in belanjaGlobal) ListTile(leading: const Icon(Icons.add_shopping_cart), title: Text(b)),
          const Divider(),
        ],
        for (final s in suppliers) ...[
          Row(children: [
            Expanded(child: Text(s, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            FilledButton.icon(
              onPressed: () => pesanWA(s),
              icon: const Icon(Icons.chat),
              label: const Text('Belanja via WA'),
            ),
          ]),
          for (final it in perlu.where((e) => e.supplier == s))
            ListTile(
              leading: Icon(Icons.circle, color: warnaStatus(it.status), size: 14),
              title: Text(it.nama),
              subtitle: Text('Stok ${angka(it.stok)} ${it.satuan} · ${it.status}'),
              trailing: Text('Order ${angka(it.rekomendasiOrder)} ${it.satuan}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          const Divider(),
        ],
      ],
    );
  }
}

// ---------- Supplier ----------
class SupplierPage extends StatelessWidget {
  const SupplierPage({super.key});
  @override
  Widget build(BuildContext context) {
    final suppliers = {for (final it in itemsGlobal) it.supplier};
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Supplier', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const Text('Kontak berdasarkan kategori barang dan per item.'),
        const SizedBox(height: 12),
        for (final s in suppliers)
          Card(
            child: ListTile(
              leading: const Icon(Icons.local_shipping, color: merah, size: 32),
              title: Text(s, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(itemsGlobal.where((it) => it.supplier == s).map((it) => it.nama).join(', ')),
              trailing: const Icon(Icons.chat, color: Color(0xFF2E9E5B)),
            ),
          ),
      ],
    );
  }
}

// ---------- Staff & Jabatan ----------
class StaffPage extends StatelessWidget {
  const StaffPage({super.key});
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: db.collection('staff').where('ownerId', isEqualTo: uid).snapshots(),
      builder: (c, s) {
        final docs = (s.data?.docs ?? []).where((d) => (d.data() as Map)['aktif'] != false).toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Staff & Jabatan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Pengguna yang sama dengan Meja Kasir. Tambah dan edit lewat panel Pengguna di Meja Kasir.',
                style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 12),
            if (s.hasError) Text('Gagal memuat: ${s.error}', style: const TextStyle(color: Colors.red)),
            for (final d in docs) _baris(d),
            const SizedBox(height: 12),
            kartuJudul('Hak Akses', 'Owner: semua panel dan cabang\nInventory: stok, resep, penerimaan, belanja, supplier, laporan\nKasir: belanja urgent masuk notifikasi penerimaan, tidak masuk APK ini\nCrew Outlet: lihat Dashboard dan Inventory', Icons.admin_panel_settings),
          ],
        );
      });
  }
  Widget _baris(QueryDocumentSnapshot d) {
    final mm = d.data() as Map;
    final jabatan = jabatanDariRole('${mm['role'] ?? 'Kasir'}');
    final nama = '${mm['nama'] ?? '-'}';
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: merah,
            child: Text(nama.isEmpty ? '?' : nama[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
        title: Text(nama, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${labelJabatan(jabatan)} · PIN ${jabatan == 'owner' ? 6 : 4} digit'),
      ),
    );
  }
}

// ---------- Laporan ----------
class LaporanPage extends StatelessWidget {
  const LaporanPage({super.key});
  @override
  Widget build(BuildContext context) {
    final nilaiStok = itemsGlobal.fold<double>(0, (a, it) => a + it.stok * it.hargaModal);
    final kritis = itemsGlobal.where((it) => it.status == 'Kritis' || it.status == 'Habis').length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Laporan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        kartuJudul('Nilai Stok Saat Ini', rp(nilaiStok), Icons.account_balance_wallet),
        kartuJudul('Item Perlu Diorder', '$kritis item Kritis atau Habis', Icons.warning_amber),
        kartuJudul('Mutasi per Bulan', 'Grafik batang masuk-keluar per item ada di Dashboard, filter item dan 3/6/12 bulan.', Icons.bar_chart),
        const SizedBox(height: 12),
        const Text('Profit Produk Jadi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        for (final it in itemsGlobal.where((e) => e.hargaJual > 0))
          ListTile(
            title: Text(it.nama),
            subtitle: Text('Modal ${rp(it.hargaModal)} · Jual ${rp(it.hargaJual)}'),
            trailing: Text('${rp(it.profit)}\n${it.margin.toStringAsFixed(1).replaceAll('.', ',')}%',
                textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
      ],
    );
  }
}

// ---------- Pengaturan ----------
class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key});
  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  bool dering = true;
  double volume = 0.8;
  String nada = 'Dering Standar';
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Pengaturan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        const Text('Poin Kemasan Take Away', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const Text('Default semua transaksi take away. Poin dapat diatur di sini.'),
        const SizedBox(height: 8),
        for (final p in ['1 cup = kresek gelas satuan 1 pcs', '2 cup = kresek ukuran 18 1 pcs', '5 cup = kresek ukuran 24 1 pcs'])
          ListTile(leading: const Icon(Icons.shopping_bag, color: merah), title: Text(p),
              trailing: const Icon(Icons.edit)),
        const Divider(height: 32),
        const Text('Notifikasi Stok', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SwitchListTile(
          title: const Text('Notifikasi berbunyi saat stok Kritis atau Habis'),
          value: dering,
          onChanged: (v) => setState(() => dering = v),
        ),
        ListTile(
          title: const Text('Nada dering'),
          subtitle: Text(nada),
          trailing: DropdownButton<String>(
            value: nada,
            items: ['Dering Standar', 'Lonceng', 'Sirine Lembut', 'Getar Saja']
                .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => nada = v!),
          ),
        ),
        ListTile(
          title: const Text('Volume dering'),
          subtitle: Slider(value: volume, onChanged: (v) => setState(() => volume = v)),
          trailing: Text('${(volume * 100).round()}%'),
        ),
        const Divider(height: 32),
        kartuJudul('Lisensi', 'Beli putus semua cabang selamanya.\nAkun terintegrasi Meja Kasir dan Meja Inventory, 2 APK terpisah.', Icons.verified),
      ],
    );
  }
}


// ---------- Poin Kemasan ----------
class PoinKemasanPage extends StatefulWidget {
  const PoinKemasanPage({super.key});
  @override
  State<PoinKemasanPage> createState() => _PoinKemasanPageState();
}
class _PoinKemasanPageState extends State<PoinKemasanPage> {
  final cupC=TextEditingController(text:'7');
  String hasilSimulasi='';
  void simulasi(){
    var sisa=int.tryParse(cupC.text.trim())??0;
    final aturan=[...poinKemasanGlobal]..sort((a,b)=>(b['minCup'] as int).compareTo(a['minCup'] as int));
    final bagian=<String>[];
    for(final a in aturan){
      final min=a['minCup'] as int;
      while(sisa>=min){bagian.add('${a['kemasan']} ${a['qty']} pcs');sisa-=min;}
    }
    setState(()=>hasilSimulasi=bagian.isEmpty?'Tidak ada kemasan':bagian.join(' + '));
  }
  void formAturan(){
    final minCup=TextEditingController(); final qty=TextEditingController(text:'1'); final poin=TextEditingController(text:'1');
    String kemasan='Kresek Gelas Satuan';
    showDialog(context:context,builder:(_)=>StatefulBuilder(builder:(context,setDlg)=>AlertDialog(
      title:const Text('Tambah Aturan Poin Kemasan'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:minCup,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Mulai dari berapa cup',border:OutlineInputBorder(),isDense:true)),
        const SizedBox(height:10),
        DropdownButtonFormField<String>(value:kemasan,decoration:const InputDecoration(labelText:'Kemasan dipakai',border:OutlineInputBorder(),isDense:true),
          items:['Kresek Gelas Satuan','Kresek Ukuran 18','Kresek Ukuran 24'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),
          onChanged:(v)=>setDlg(()=>kemasan=v!)),
        const SizedBox(height:10),
        TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Qty kemasan (pcs)',border:OutlineInputBorder(),isDense:true)),
        const SizedBox(height:10),
        TextField(controller:poin,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Poin kemasan',border:OutlineInputBorder(),isDense:true)),
      ]),
      actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Batal')),
        FilledButton(onPressed:(){
          setState(()=>poinKemasanGlobal.add({'minCup':int.tryParse(minCup.text)??1,'kemasan':kemasan,'qty':int.tryParse(qty.text)??1,'poin':int.tryParse(poin.text)??1}));
          Navigator.pop(context);
        },child:const Text('Simpan Aturan'))])));
  }
  @override
  Widget build(BuildContext context){
    final aturan=[...poinKemasanGlobal]..sort((a,b)=>(a['minCup'] as int).compareTo(b['minCup'] as int));
    return ListView(padding:const EdgeInsets.all(16),children:[
      Row(children:[const Expanded(child:Text('Poin Kemasan',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),
        FilledButton.icon(onPressed:formAturan,icon:const Icon(Icons.add),label:const Text('Tambah Aturan'))]),
      const Text('Default semua transaksi take away. Aturan ini menentukan kresek yang terpotong stok otomatis saat penjualan di Meja Kasir.'),
      const SizedBox(height:12),
      for(final a in aturan)
        Card(child:ListTile(leading:const Icon(Icons.shopping_bag,color:merah,size:32),
          title:Text('${a['minCup']} cup = ${a['kemasan']} ${a['qty']} pcs',style:const TextStyle(fontWeight:FontWeight.bold)),
          subtitle:Text('Poin kemasan: ${a['poin']}'),
          trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()=>setState(()=>poinKemasanGlobal.remove(a))))),
      const SizedBox(height:16),
      const Text('Simulasi Kemasan',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
      const SizedBox(height:8),
      Row(children:[Expanded(child:TextField(controller:cupC,keyboardType:TextInputType.number,
        decoration:const InputDecoration(labelText:'Jumlah cup dalam 1 transaksi',border:OutlineInputBorder(),isDense:true))),
        const SizedBox(width:10),
        FilledButton(onPressed:simulasi,child:const Text('Hitung'))]),
      if(hasilSimulasi.isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),
        child:Text('Kemasan terpotong: $hasilSimulasi',style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
    ]);
  }
}

// ---------- Belanja Kasir ----------
class BelanjaKasirPage extends StatefulWidget {
  const BelanjaKasirPage({super.key});
  @override
  State<BelanjaKasirPage> createState() => _BelanjaKasirPageState();
}
class _BelanjaKasirPageState extends State<BelanjaKasirPage> {
  String item='Gula Pasir';
  final qty=TextEditingController(); final harga=TextEditingController();
  final toko=TextEditingController(); final alasan=TextEditingController();
  void kirim(){
    if(qty.text.trim().isEmpty)return;
    final satuan=itemsGlobal.firstWhere((e)=>e.nama==item,orElse:()=>itemsGlobal.first).satuan;
    setState((){
      belanjaKasirGlobal.insert(0,{'item':item,'qty':'${qty.text.trim()} $satuan','harga':rp(parseAngka(harga.text)),
        'toko':toko.text.trim().isEmpty?'-':toko.text.trim(),'kasir':'Budi (Kasir)','status':'Menunggu diterima inventory'});
      penerimaanGlobal.insert(0,{'judul':'Belanja kasir: $item ${qty.text.trim()} $satuan','dari':'Budi (Kasir) · Cabang A','status':'Menunggu diterima'});
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Push notifikasi terkirim ke pemegang inventory. Stok bertambah setelah diterima manual di panel Penerimaan.')));
  }
  @override
  Widget build(BuildContext context){
    return ListView(padding:const EdgeInsets.all(16),children:[
      const Text('Belanja Kasir',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
      const Text('Untuk belanja urgent saat stok supplier menipis. Inventory mendapat push notifikasi, barang diterima manual oleh pemegang inventory.'),
      const SizedBox(height:12),
      DropdownButtonFormField<String>(value:item,decoration:const InputDecoration(labelText:'Barang dibeli',border:OutlineInputBorder(),isDense:true),
        items:itemsGlobal.map((e)=>DropdownMenuItem(value:e.nama,child:Text(e.nama))).toList(),
        onChanged:(v)=>setState(()=>item=v!)),
      const SizedBox(height:10),
      TextField(controller:qty,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Qty dibeli',border:OutlineInputBorder(),isDense:true)),
      const SizedBox(height:10),
      TextField(controller:harga,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Total harga belanja (Rp)',border:OutlineInputBorder(),isDense:true)),
      const SizedBox(height:10),
      TextField(controller:toko,decoration:const InputDecoration(labelText:'Beli di toko mana',border:OutlineInputBorder(),isDense:true)),
      const SizedBox(height:10),
      TextField(controller:alasan,decoration:const InputDecoration(labelText:'Alasan urgent',border:OutlineInputBorder(),isDense:true)),
      const SizedBox(height:12),
      FilledButton.icon(onPressed:kirim,icon:const Icon(Icons.notifications_active),label:const Text('Kirim ke Inventory')),
      const SizedBox(height:20),
      const Text('Riwayat Belanja Kasir',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
      for(final b in belanjaKasirGlobal)
        Card(child:ListTile(leading:const Icon(Icons.receipt_long,color:merah,size:32),
          title:Text('${b['item']} ${b['qty']} · ${b['harga']}',style:const TextStyle(fontWeight:FontWeight.bold)),
          subtitle:Text('${b['kasir']} · ${b['toko']}\n${b['status']}'),isThreeLine:true)),
    ]);
  }
}

// ---------- Mutasi ----------
class MutasiPage extends StatefulWidget {
  const MutasiPage({super.key});
  @override
  State<MutasiPage> createState() => _MutasiPageState();
}
class _MutasiPageState extends State<MutasiPage> {
  String filter='Semua'; String cari='';
  Color warnaJenis(String j)=>switch(j){'Masuk'=>const Color(0xFF2E9E5B),'Keluar'=>const Color(0xFFE5484D),
    'Produksi'=>const Color(0xFF5B8DEF),_=>const Color(0xFFF2B705)};
  void formMutasi(){
    String item=itemsGlobal.first.nama; String jenis='Penyesuaian';
    final qty=TextEditingController(); final ket=TextEditingController();
    showDialog(context:context,builder:(_)=>StatefulBuilder(builder:(context,setDlg)=>AlertDialog(
      title:const Text('Catat Mutasi Manual'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:item,decoration:const InputDecoration(labelText:'Barang',border:OutlineInputBorder(),isDense:true),
          items:itemsGlobal.map((e)=>DropdownMenuItem(value:e.nama,child:Text(e.nama))).toList(),onChanged:(v)=>setDlg(()=>item=v!)),
        const SizedBox(height:10),
        DropdownButtonFormField<String>(value:jenis,decoration:const InputDecoration(labelText:'Jenis mutasi',border:OutlineInputBorder(),isDense:true),
          items:['Masuk','Keluar','Produksi','Penyesuaian'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),onChanged:(v)=>setDlg(()=>jenis=v!)),
        const SizedBox(height:10),
        TextField(controller:qty,decoration:const InputDecoration(labelText:'Qty (mis. +5 kg / -2 pcs)',border:OutlineInputBorder(),isDense:true)),
        const SizedBox(height:10),
        TextField(controller:ket,decoration:const InputDecoration(labelText:'Keterangan',border:OutlineInputBorder(),isDense:true)),
      ]),
      actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Batal')),
        FilledButton(onPressed:(){
          setState(()=>mutasiGlobal.insert(0,{'tgl':'Baru saja','item':item,'jenis':jenis,'qty':qty.text.trim(),'akhir':'-','ket':ket.text.trim()}));
          Navigator.pop(context);
        },child:const Text('Simpan Mutasi'))])));
  }
  @override
  Widget build(BuildContext context){
    final tampil=mutasiGlobal.where((e)=>(filter=='Semua'||e['jenis']==filter)&&
      e['item']!.toLowerCase().contains(cari.toLowerCase())).toList();
    return Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(16,16,16,8),child:Row(children:[
        const Expanded(child:Text('Mutasi Barang',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),
        FilledButton.icon(onPressed:formMutasi,icon:const Icon(Icons.add),label:const Text('Catat Mutasi'))])),
      Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:TextField(
        decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Cari barang...',border:OutlineInputBorder(),isDense:true),
        onChanged:(v)=>setState(()=>cari=v))),
      SizedBox(height:48,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:16,vertical:6),
        children:[for(final f in ['Semua','Masuk','Keluar','Produksi','Penyesuaian'])
          Padding(padding:const EdgeInsets.only(right:8),child:ChoiceChip(label:Text(f),selected:filter==f,
            onSelected:(_)=>setState(()=>filter=f)))])),
      Expanded(child:ListView.builder(itemCount:tampil.length,itemBuilder:(context,i){
        final e=tampil[i];
        return Container(color:i.isEven?Colors.white:const Color(0xFFFFF4F4),
          padding:const EdgeInsets.symmetric(horizontal:16,vertical:10),
          child:Row(children:[
            Container(width:10,height:44,decoration:BoxDecoration(color:warnaJenis(e['jenis']!),borderRadius:BorderRadius.circular(6))),
            const SizedBox(width:12),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(e['item']!,style:const TextStyle(fontWeight:FontWeight.bold)),
              Text('${e['jenis']} · ${e['tgl']}\n${e['ket']}',style:const TextStyle(fontSize:13,color:Colors.black54)),
            ])),
            Column(crossAxisAlignment:CrossAxisAlignment.end,children:[
              Text(e['qty']!,style:TextStyle(fontWeight:FontWeight.bold,color:warnaJenis(e['jenis']!))),
              Text('Stok akhir ${e['akhir']}',style:const TextStyle(fontSize:13,color:Colors.black54)),
            ]),
          ]));
      })),
    ]);
  }
}

class MenuItem {
  final String label; final IconData ikon;
  const MenuItem(this.label, this.ikon);
}

class HomePage extends StatefulWidget {
  final Staff staff;
  const HomePage({super.key, required this.staff});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool sidebarTerbuka = true; // bisa dilipat jadi ikon saja
  int menuAktif = 0;

  List<MenuItem> get menus {
    final semua = <MenuItem>[
      const MenuItem('Dashboard', Icons.dashboard),
      const MenuItem('Inventory', Icons.inventory_2),
      const MenuItem('Resep & Produksi', Icons.menu_book),
      const MenuItem('Penerimaan', Icons.move_to_inbox),
      const MenuItem('Daftar Belanja', Icons.shopping_cart),
      const MenuItem('Belanja Kasir', Icons.receipt_long),
      const MenuItem('Mutasi', Icons.swap_vert),
      const MenuItem('Poin Kemasan', Icons.shopping_bag),
      const MenuItem('Supplier', Icons.local_shipping),
      const MenuItem('Staff & Jabatan', Icons.people),
      const MenuItem('Laporan', Icons.bar_chart),
      const MenuItem('Pengaturan', Icons.settings),
    ];
    if (widget.staff.jabatan == 'crew') {
      return semua.where((m) => ['Dashboard', 'Inventory'].contains(m.label)).toList();
    }
    if (widget.staff.jabatan == 'inventory') {
      return semua.where((m) => m.label != 'Staff & Jabatan').toList();
    }
    return semua;
  }

  Widget sidebar({required bool lebarPenuh}) {
    final tampilLabel = lebarPenuh || sidebarTerbuka;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: tampilLabel ? 248 : 78,
      color: const Color(0xFF8B0E14),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset('assets/icon.png', width: 46, height: 46),
                  ),
                  if (tampilLabel) ...[
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('Meja\nInventory',
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, height: 1.1)),
                    ),
                  ],
                  if (!lebarPenuh)
                    IconButton(
                      tooltip: sidebarTerbuka ? 'Lipat sidebar' : 'Buka sidebar',
                      icon: Icon(sidebarTerbuka ? Icons.chevron_left : Icons.chevron_right, color: Colors.white),
                      onPressed: () => setState(() => sidebarTerbuka = !sidebarTerbuka),
                    ),
                ],
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                itemCount: menus.length,
                itemBuilder: (context, i) {
                  final aktif = i == menuAktif;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Material(
                      color: aktif ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() => menuAktif = i);
                          if (lebarPenuh) Navigator.pop(context); // tutup drawer HP
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                          child: Row(
                            mainAxisAlignment: tampilLabel ? MainAxisAlignment.start : MainAxisAlignment.center,
                            children: [
                              Icon(menus[i].ikon, color: aktif ? merah : Colors.white, size: 26),
                              if (tampilLabel) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(menus[i].label,
                                      style: TextStyle(
                                          color: aktif ? merah : Colors.white,
                                          fontSize: 16,
                                          fontWeight: aktif ? FontWeight.bold : FontWeight.normal)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(widget.staff.nama[0], style: const TextStyle(color: merah, fontWeight: FontWeight.bold)),
              ),
              title: tampilLabel
                  ? Text(widget.staff.nama, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
                  : null,
              subtitle: tampilLabel
                  ? Text('${labelJabatan(widget.staff.jabatan)} · ${widget.staff.cabang}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12))
                  : null,
              trailing: tampilLabel
                  ? IconButton(
                      tooltip: 'Ganti pengguna',
                      icon: const Icon(Icons.logout, color: Colors.white),
                      onPressed: () => Navigator.pushReplacement(
                          context, MaterialPageRoute(builder: (_) => const PilihStaffPage())),
                    )
                  : null,
              onTap: tampilLabel
                  ? null
                  : () => Navigator.pushReplacement(
                      context, MaterialPageRoute(builder: (_) => const PilihStaffPage())),
            ),
          ],
        ),
      ),
    );
  }

  Widget isiDashboard() {
    final lebar = MediaQuery.of(context).size.width;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Grafik langsung muncul setelah login
        if (lebar > 800)
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Donut(judul: 'Komposisi Status Stok', data: statusStok, tengah: '17\nItem')),
              SizedBox(width: 12),
              Expanded(child: Donut(judul: 'Nilai Stok per Kategori', data: nilaiKategori, tengah: 'Nilai\nStok')),
            ],
          )
        else ...[
          const Donut(judul: 'Komposisi Status Stok', data: statusStok, tengah: '17\nItem'),
          const SizedBox(height: 12),
          const Donut(judul: 'Nilai Stok per Kategori', data: nilaiKategori, tengah: 'Nilai\nStok'),
        ],
        const SizedBox(height: 12),
        const GrafikBatangMutasi(),
      ],
    );
  }

  Widget isiHalaman() {
    if (menuAktif == 0) return isiDashboard();
    switch (menus[menuAktif].label) {
      case 'Inventory': return const InventoryPage();
      case 'Resep & Produksi': return const ResepPage();
      case 'Penerimaan': return const PenerimaanPage();
      case 'Daftar Belanja': return const BelanjaPage();
      case 'Belanja Kasir': return const BelanjaKasirPage();
      case 'Mutasi': return const MutasiPage();
      case 'Poin Kemasan': return const PoinKemasanPage();
      case 'Supplier': return const SupplierPage();
      case 'Staff & Jabatan': return const StaffPage();
      case 'Laporan': return const LaporanPage();
      case 'Pengaturan': return const PengaturanPage();
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(menus[menuAktif].ikon, size: 72, color: merah),
            const SizedBox(height: 16),
            Text(menus[menuAktif].label, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Halaman ini dibangun di tahap berikutnya.\nSidebar dan navigasinya sudah berfungsi.',
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.of(context).size.width;
    final pakaiSidebarTetap = lebar >= 700; // tablet / HP landscape
    return Scaffold(
      appBar: AppBar(
        title: Text(menus[menuAktif].label),
        backgroundColor: merah,
        foregroundColor: Colors.white,
        leading: pakaiSidebarTetap
            ? IconButton(
                tooltip: sidebarTerbuka ? 'Lipat sidebar' : 'Buka sidebar',
                icon: const Icon(Icons.menu),
                onPressed: () => setState(() => sidebarTerbuka = !sidebarTerbuka),
              )
            : null, // HP portrait: tombol hamburger bawaan membuka drawer
      ),
      drawer: pakaiSidebarTetap ? null : Drawer(child: sidebar(lebarPenuh: true)),
      body: pakaiSidebarTetap
          ? Row(children: [sidebar(lebarPenuh: false), Expanded(child: isiHalaman())])
          : isiHalaman(),
    );
  }
}
