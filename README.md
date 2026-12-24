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
