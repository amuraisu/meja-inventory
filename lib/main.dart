
import 'package:flutter/material.dart';

void main() => runApp(const MejaInventoryApp());

const merah = Color(0xFFC61820);

class Staff {
  final String nama;
  final String jabatan; // owner, kasir, inventory, crew
  final String pin;
  final String cabang;
  const Staff(this.nama, this.jabatan, this.pin, this.cabang);
}

const daftarStaff = <Staff>[
  Staff('Owner', 'owner', '123456', 'Semua Cabang'),
  Staff('Budi', 'kasir', '1111', 'Cabang A'),
  Staff('Sari', 'inventory', '2222', 'Cabang A'),
  Staff('Dodi', 'crew', '3333', 'Cabang A'),
];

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
      home: const LoginTokoPage(),
    );
  }
}

class LoginTokoPage extends StatefulWidget {
  const LoginTokoPage({super.key});
  @override
  State<LoginTokoPage> createState() => _LoginTokoPageState();
}

class _LoginTokoPageState extends State<LoginTokoPage> {
  final user = TextEditingController(text: 'mazayakitchen');
  final pass = TextEditingController();
  String? error;

  void masuk() {
    // Tahap 1: akun contoh. Tahap berikutnya diganti Firebase Auth akun toko
    // yang sama dengan Meja Kasir, lisensi dibaca dari stores/{idToko}/lisensi.
    if (user.text.trim().isEmpty || pass.text.isEmpty) {
      setState(() => error = 'Isi username dan password akun toko');
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const PilihStaffPage()),
    );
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
                    onPressed: masuk,
                    child: const Text('Masuk', style: TextStyle(fontSize: 18)),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Contoh tahap 1: password isi bebas.\nLisensi contoh: Inventory aktif, beli putus semua cabang.',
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
      appBar: AppBar(title: const Text('Siapa yang bertugas?'), backgroundColor: merah, foregroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Pilih nama, lalu masukkan PIN', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          for (final s in daftarStaff)
            Card(
              child: ListTile(
                leading: CircleAvatar(backgroundColor: merah, child: Text(s.nama[0], style: const TextStyle(color: Colors.white))),
                title: Text(s.nama, style: const TextStyle(fontSize: 18)),
                subtitle: Text('${labelJabatan(s.jabatan)} · ${s.cabang}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PinPage(staff: s))),
              ),
            ),
        ],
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
      if (pin == widget.staff.pin) {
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
          SnackBar(content: Text('PIN salah ($salah kali). Contoh PIN ${widget.staff.nama}: ${widget.staff.pin}')),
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
        title: Text('${menus[menuAktif].label} · v0.1.3'),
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
