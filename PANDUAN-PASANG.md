# Tipo: Panduan Pasang / Install Guide

Bahasa Indonesia di bagian atas, English below.

---

## Bahasa Indonesia

Tipo adalah aplikasi kasir, stok, piutang, dan hutang untuk banyak toko. Seluruh aplikasi ada di satu `index.html` (HTML/CSS/JS biasa, bisa dipasang sebagai PWA) dan backend Supabase (Postgres + Auth). Tidak perlu server sendiri dan tidak perlu build.

Aplikasi punya dua bahasa, **Indonesia** dan **English**. Pengguna memilihnya di layar masuk (tombol kecil di bawah) atau di Pengaturan > Tampilan & Bantuan. Nota, surat jalan, laporan cetak, dan gambar nota JPG mengikuti bahasa yang dipilih.

### Isi folder

| Berkas | Fungsi |
|---|---|
| `index.html` | Seluruh aplikasi (tampilan, antrean offline, cetak, dua bahasa) |
| `config.js` | URL dan kunci publik Supabase milik Anda |
| `schema.sql` | Tabel, keamanan, dan fungsi database (aman dijalankan ulang) |
| `manifest.webmanifest`, `sw.js`, `icon-192.png`, `icon-512.png`, `icon-maskable-512.png`, `apple-touch-icon.png`, `icon.svg` | PWA: pasang di layar utama dan tampil offline |
| `jsqr.js` | Pembaca QR (QRIS) |
| `logo-TB-Jaya-Perkasa.png` | Contoh logo toko (boleh diganti) |
| `contoh-nota-penjualan-ID.pdf`, `contoh-nota-penjualan-EN.pdf`, `contoh-surat-jalan-ID.pdf`, `contoh-surat-jalan-EN.pdf` | Contoh nota dan surat jalan 9,5 x 5,5 inci (Indonesia dan English), tidak perlu diunggah |

Semua berkas ada di **satu folder**, tanpa subfolder.

### 1. Buat proyek Supabase
1. Buka <https://supabase.com>, masuk, lalu **New project**.
2. Isi nama, kata sandi database yang kuat, dan region yang dekat dengan toko (misalnya Singapore).
3. Tunggu proyek siap.

### 2. Jalankan SQL
1. Buka **SQL Editor > New query**.
2. Tempel seluruh isi `schema.sql`, lalu **Run**.
3. Kalau muncul `permission denied for schema public`, ubah **Role** di sebelah tombol Run menjadi `postgres`, lalu Run lagi.
4. Hasil yang benar: "Success". SQL boleh dijalankan ulang kapan saja (misalnya setelah pembaruan). Data tidak pernah dihapus.

Yang dibuat: tabel toko, anggota, barang, penjualan, pembelian, biaya, shift, dokumen, dan catatan aktivitas. Semua tabel dikunci dengan Row Level Security tanpa kebijakan, sehingga browser tidak bisa membaca atau menulis tabel langsung. Aplikasi hanya memakai fungsi `tipo_api`, `tipo_toko_saya`, `tipo_buat_toko`, dan `tipo_gabung`.

### 3. Aktifkan "Confirm email" (penting)
**Authentication > Providers > Email > Confirm email: aktif.**

Staf diundang lewat alamat email. Tanpa konfirmasi email, orang lain bisa mendaftar dengan email staf dan ikut masuk ke toko.

Disarankan juga: isi **Authentication > URL Configuration > Site URL** dengan alamat hosting Anda.

### 4. Isi config.js
Dari **Project Settings > API** salin:
- **Project URL** ke `supabaseUrl`
- Kunci **anon / publishable** ke `anonKey`

```js
window.TBJP = {
  supabaseUrl: "https://abcdefghijkl.supabase.co",
  anonKey: "eyJhbGciOi...",
};
```
Jangan pernah memasukkan kunci `service_role` ke `config.js`.

### 5. Unggah ke hosting
Unggah semua berkas (kecuali file `contoh-*.pdf`, `schema.sql`, dan `PANDUAN-PASANG.md`) ke hosting statis **HTTPS** (wajib untuk PWA, kamera, Bluetooth, dan USB). Contoh: Netlify, Cloudflare Pages, Vercel (seret dan lepas folder), GitHub Pages, atau cPanel (`public_html`).

Buka alamatnya, **Daftar**, buat toko, dan ikuti daftar langkah awal di Dashboard. Di HP pilih "Tambahkan ke layar utama".

### Pemakaian harian
- **Staf:** Pengaturan > Staf & PIN > tambah lewat email. Staf cukup mendaftar atau masuk dengan email itu, otomatis masuk ke toko. Kode undangan tersedia sebagai cara alternatif. Pemilik mengatur izin tiap staf.
- **PIN kasir:** tiap anggota bisa memasang PIN 4 sampai 6 angka untuk mengunci layar kasir.
- **Offline:** penjualan, pembayaran, biaya, pembelian, dan mutasi stok yang dibuat tanpa internet masuk antrean di perangkat dan terkirim otomatis saat online (tidak tercatat dua kali).
- **Cetak** (Pengaturan > Toko & Printer):
  - *Continuous form 9,5 x 5,5 inci:* di jendela cetak pilih ukuran kertas 9,5 x 5,5 inci dan margin **None**. Buat ukuran khusus di driver printer bila belum ada. "Simpan sebagai PDF" menghasilkan tata letak yang sama.
  - *Gambar JPG / WhatsApp:* satu desain dengan form, dibagikan lewat menu bagikan HP.
  - *Struk thermal 58/80 mm:* Bluetooth atau USB (Chrome/Edge di Android, Windows, macOS, ChromeOS). iPhone/iPad tidak mendukung Web Bluetooth/USB, gunakan form atau JPG.
  - *Form kontinu 9,5 inci (80 kolom):* kirim teks polos plus pindah halaman ke printer dot matrix lewat USB/Bluetooth.
- **Impor barang:** Data Barang > Impor dari Excel / CSV. Unduh templatenya dulu.
- **Cadangan:** Pengaturan > Cadangan Data mengunduh seluruh data toko sebagai file Excel.

### Pembaruan
Ganti berkas di hosting (jangan timpa `config.js` Anda) dan jalankan `schema.sql` terbaru. Pengguna mendapat versi baru saat berikutnya online.

### Catatan keamanan
- Browser hanya memegang kunci publik dan token sesi pengguna.
- Setiap tabel: RLS aktif, tanpa kebijakan, tanpa hak akses langsung.
- `tipo_api` memeriksa keanggotaan dan izin di setiap panggilan. Semua penulisan dikunci per toko supaya nomor nota dan stok konsisten.
- Tindakan penting (batal nota, retur, diskon, ubah harga, hapus data, ubah anggota) tercatat di Catatan Aktivitas.

---

## English

Tipo is a point-of-sale, inventory, receivables and payables app for many shops. The whole app is one `index.html` (plain HTML/CSS/JS, installable as a PWA) plus a Supabase backend (Postgres + Auth). No server of your own and no build step.

The app has two languages, **Indonesian** and **English**. Users pick one on the login screen (small buttons at the bottom) or in Settings > Appearance & Help. Receipts, delivery notes, printed reports and the JPG receipt image follow the chosen language.

### Files
`index.html` (the app), `config.js` (your Supabase URL and public key), `schema.sql` (database, safe to run again), PWA files (`manifest.webmanifest`, `sw.js`, icons), `jsqr.js` (QR reader), `logo-TB-Jaya-Perkasa.png` (sample shop logo, replaceable), the four `contoh-*.pdf` files (sample 9.5 x 5.5 in receipt and delivery note, Indonesian and English; do not upload).

### Steps
1. **Create a Supabase project** at <https://supabase.com> (pick a region near your shops).
2. **Run the SQL:** SQL Editor > New query > paste all of `schema.sql` > Run. If you see `permission denied for schema public`, set the **Role** next to Run to `postgres` and run again. It never deletes data.
3. **Enable "Confirm email"** (Authentication > Providers > Email). Staff are invited by email; without confirmation anyone could register with a staff email and join the shop. Also set the **Site URL**.
4. **Fill in `config.js`** with the Project URL (`supabaseUrl`) and the anon/publishable key (`anonKey`). Never use the `service_role` key.
5. **Upload to HTTPS static hosting** (Netlify, Cloudflare Pages, Vercel, GitHub Pages, cPanel). Open the URL, sign up, create your shop and follow the starter checklist. On phones use "Add to Home screen".

### Daily use, in short
Staff are added by email (or one-time invite code) with per-person permissions; each user can set a 4 to 6 digit PIN to lock the cashier screen. Transactions made offline are queued and sent automatically. Printing: continuous form 9.5 x 5.5 in (choose that paper size and margins None, or Save as PDF), JPG for WhatsApp, thermal 58/80 mm over Bluetooth/USB, and a 9.5 inch (80 column) plain-text mode for dot-matrix printers. Import items from Excel/CSV; download a full Excel backup under Settings > Data Backup.

### Updating
Replace the files on your hosting (keep your own `config.js`) and run the newest `schema.sql`.
