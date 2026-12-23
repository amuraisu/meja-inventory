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

class HomePage extends StatelessWidget {
  final Staff staff;
  const HomePage({super.key, required this.staff});

  List<(IconData, String, String)> get menu {
    final semua = <(IconData, String, String)>[
      (Icons.dashboard, 'Dashboard', 'Pie chart stok dan peringatan'),
      (Icons.table_rows, 'Inventory', 'Tabel stok per cabang'),
      (Icons.menu_book, 'Resep & Produksi', 'Resep per cup dan per batch'),
      (Icons.inbox, 'Penerimaan', 'Terima belanja kasir manual'),
      (Icons.shopping_cart, 'Daftar Belanja', 'Order minimal aman per supplier'),
      (Icons.store, 'Supplier', 'Kontak per kategori dan per item'),
      (Icons.people, 'Staff & Jabatan', 'Kelola staff dan PIN'),
      (Icons.assessment, 'Laporan', 'Nilai stok, margin, opname'),
    ];
    if (staff.jabatan == 'crew') {
      return semua.where((m) => ['Dashboard', 'Inventory'].contains(m.$2)).toList();
    }
    if (staff.jabatan == 'inventory') {
      return semua.where((m) => m.$2 != 'Staff & Jabatan').toList();
    }
    return semua;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meja Inventory'),
        backgroundColor: merah, foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Ganti pengguna',
            onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PilihStaffPage())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: const Color(0xFFFFF1F1),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: merah, child: Text(staff.nama[0], style: const TextStyle(color: Colors.white))),
              title: Text('${staff.nama} · ${labelJabatan(staff.jabatan)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              subtitle: Text('${staff.cabang} · Lisensi beli putus semua cabang'),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12, crossAxisSpacing: 12,
            children: [
              for (final m in menu)
                Card(
                  child: InkWell(
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${m.$2}: dibangun di tahap berikutnya')),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(m.$1, size: 42, color: merah),
                          const SizedBox(height: 8),
                          Text(m.$2, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                          Text(m.$3, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
