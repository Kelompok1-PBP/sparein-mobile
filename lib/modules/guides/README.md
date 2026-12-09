# M3 Panduan Perbaikan

**Penanggung jawab**

Hanna Zerlina Razaq Putri Wicaksono (2506594692)

Pilih tab **Panduan** untuk membuka katalog. Cari berdasarkan judul,
perangkat, atau isi ringkasan. Gunakan filter perangkat, kesulitan, dan
durasi maksimum untuk mempersempit hasil. Tarik ke bawah untuk menyegarkan
daftar. Ketuk kartu untuk melihat ringkasan, peringatan, dan urutan langkah.
Menu di kanan atas membuka **Panduan Tersimpan**. Tandai panduan dengan
ikon simpan. Simpanan disimpan di perangkat untuk akun yang aktif.

Pilih **Tulis panduan** untuk masuk dan membuka formulir. Isi info dasar,
peringatan, serta langkah perbaikan. Centang **Terbitkan sekarang** untuk
menampilkan panduan di katalog publik. Isian yang disimpan tanpa centang
akan menjadi draf. Django memeriksa izin kontributor atau admin saat
formulir dibuka dan saat disimpan.

## Data Django

Modul memakai `GET /api/guides/` yang tersedia pada Django Sparein. Pencarian
dan filter berlaku untuk kumpulan `results` yang dikembalikan oleh endpoint.
Gunakan `API_BASE_URL` untuk menunjuk server Django. Jika backend tim
memindahkan rute, atur `GUIDES_API_PATH` saat menjalankan aplikasi atau
membangun APK.

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Peringatan keselamatan selalu ditampilkan jika tersedia. Penjelasan dan
gambar langkah muncul saat Django menyertakan `detail` pada langkah itu.
Di Android, masuk dari modul Panduan memakai sesi Django selama aplikasi
berjalan. Formulir memuat pilihan perangkat dari `GET /guides/create/` dan
menyimpan ke rute yang sama dengan token CSRF serta data formulir Django.
Di Flutter web, tautan masuk dan tulis terbuka di situs Sparein.
Catatan perbaikan dibuka di halaman Jurnal Django.

## Impor dari iFixit

1. Masuk ke situs Django Sparein sebagai kontributor atau admin, lalu
   buka `/guides/import/`.
2. Masukkan ID numerik dari URL iFixit dan pilih model perangkat yang tepat.
   Jika sumber tidak menyediakan durasi, isi estimasi dalam menit.
3. Buka draf yang baru dibuat. Siapkan judul, ringkasan, peringatan, dan langkah
   dalam bahasa Indonesia. Periksa gambar, atribusi, dan tautan sumber sebelum
   menerbitkan.
4. Setelah terbit, tarik ke bawah di tab **Panduan** untuk memuat katalog baru.

Backend menolak ID iFixit yang sudah pernah diimpor. Contoh ID `140578`
merujuk ke [panduan kartu SIM iPhone 12](https://www.ifixit.com/Guide/iPhone+12+SIM+Card+Replacement/140578).
