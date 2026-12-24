# Meja Inventory APK - Tahap 1.1 - Halaman Awal Grafik

Isi tahap ini: login akun toko, pilih staff, PIN sesuai jabatan,
menu tampil sesuai jabatan, kasir ditolak masuk APK Inventory.

## Cara build APK lewat GitHub Actions
1. Buat repo baru, contoh: meja-inventory
2. Upload isi zip ini ke repo (folder lib, pubspec.yaml, .github)
3. Buka tab Actions, jalankan "Build Meja Inventory APK"
4. Download artifact meja-inventory-apk, isinya app-release.apk
5. Install di hape untuk dicoba

## Akun dan PIN contoh
- Username: mazayakitchen, password bebas
- Owner PIN 123456
- Budi Kasir PIN 1111 (ditolak masuk inventory)
- Sari Inventory PIN 2222
- Dodi Crew PIN 3333

## Berikutnya
- Sambungkan Firebase Auth + Firestore akun toko yang sama dengan Meja Kasir
  (perlu google-services.json dari project Firebase meja-kasir)
- Tahap 2 master produk dan stok per cabang


## Perubahan 0.1.1
- Setelah PIN, halaman awal langsung grafik, tanpa tekan tombol Dashboard.
- Diagram lingkaran Komposisi Status Stok dan Nilai Stok per Kategori.
- Grafik batang Mutasi Barang per Bulan: hijau masuk, merah keluar,
  filter item dan filter tanggal cepat 3/6/12 bulan terakhir.
- Data grafik masih contoh, tahap berikutnya diambil dari mutasi Firestore.


## Perubahan 0.1.2 - Icon terkunci + Sidebar lipat
- Icon Mi putih tebal terkunci, masuk assets/icon.png dan jadi icon APK.
- Sidebar merah tua bisa dilipat: tombol hamburger / panah, mode lebar
  ikon + tulisan, mode lipat ikon saja dengan animasi.
- Tablet dan HP landscape sidebar tetap di kiri, HP portrait jadi drawer geser.
- Menu: Dashboard, Inventory, Resep & Produksi, Penerimaan, Daftar Belanja,
  Supplier, Staff & Jabatan, Laporan, Pengaturan. Crew hanya Dashboard +
  Inventory, Inventory tanpa Staff & Jabatan.
- Dashboard tetap langsung grafik setelah PIN.


## Perubahan 0.1.3 - Icon final terkunci
- Icon final: M kuning berbentuk boks kardus terbuka, i putih sebagai rangka
  tengah kardus, titik i matahari kuning bersinar, dasar merah.
- Menggantikan icon sebelumnya di assets/icon.png, jadi icon APK dan
  kepala sidebar.


## Perubahan 0.2.0 - Halaman Inventory
- Tabel baris rapat: Item, Kategori, Stok, Status, Harga Modal, Harga Jual,
  Profit dan Margin rupiah + persen. Geser mendatar di HP portrait.
- Pencarian item, filter kategori, filter status.
- Status otomatis dari titik pesan ulang: pemakaian per hari x hari datang
  + stok minimum. Aman, Menipis, Kritis, Habis, Tidak Terbatas.
- Ketuk baris: detail supplier, rumus titik pesan ulang, rekomendasi order
  minimal aman, tombol Masuk Daftar Belanja.
- Data masih contoh, tahap berikutnya tambah/edit item dan simpan Firestore.


## Perubahan 0.3.0 - Semua Panel
- Resep & Produksi: resep per produk, batch Teh Racik 20 liter
  (gula 2,5 kg, biang 250 gram, air 20 liter), aturan kemasan take away.
- Penerimaan: notifikasi belanja kasir, terima manual baru stok bertambah.
- Daftar Belanja: otomatis per supplier, pesan WhatsApp tersusun otomatis.
- Supplier per kategori dan item, Staff & Jabatan beserta hak akses.
- Laporan: nilai stok, item perlu order, profit dan margin produk jadi.
- Pengaturan: poin kemasan, notifikasi dering dapat diatur nada dan volume,
  lisensi beli putus semua cabang selamanya.
- Data masih contoh lokal, berikutnya sambung Firebase akun Meja Kasir.
