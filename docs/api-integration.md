# Login dan dashboard

API bawaan Flutter adalah `https://chat.mannakampus.co.id/api/v1`. Jalankan Chrome pada origin yang diizinkan backend:

```sh
flutter run -d chrome --web-port=5173 --dart-define=API_BASE_URL=https://chat.mannakampus.co.id/api/v1
```

Backend: `CORS_ALLOWED_ORIGINS=http://localhost:5173`. Chrome menyimpan token hanya dalam memori, sehingga refresh tab memerlukan login lagi. Android/iOS memakai secure storage perangkat untuk memulihkan sesi. Penyimpanan aman native memakai flutter_secure_storage; implementasi web paket ini memakai localStorage, sehingga sengaja tidak dipakai untuk token browser.

`web_dev_config.yaml` menetapkan host localhost dan port 5173, termasuk saat menjalankan `flutter run -d chrome` tanpa opsi port. Setelah mengubah konfigurasi ini, hentikan proses Flutter lama dan jalankan ulang. Membuka aplikasi dari port acak lain akan ditolak CORS backend.

Android Emulator juga memakai domain HTTPS tersebut secara default. Jika ingin menguji backend lokal yang dijalankan dengan `air`, override alamatnya:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8082/api/v1
```

HP fisik memakai IP PC pada jaringan yang sama. HTTP Android hanya diizinkan pada build debug. Release wajib memakai API_BASE_URL HTTPS, misalnya:

```sh
flutter build apk --dart-define=API_BASE_URL=https://chat.mannakampus.co.id/api/v1
```

Tidak ada password/token/server secret dalam konfigurasi build. Jangan mematikan verifikasi sertifikat. Backup Android dinonaktifkan untuk menghindari penyalinan penyimpanan sesi ke perangkat lain.

Alur: login memanggil `/auth/login`, sesi tersimpan native diverifikasi melalui `/auth/me`, dashboard memanggil `/dashboard`. Sebelum request terautentikasi, token yang tersisa kurang dari lima menit dirotasi melalui `/auth/refresh`; refresh bersamaan disatukan. Token kedaluwarsa atau respons 401 mengembalikan halaman login. Refresh dilakukan saat ada request, bukan timer selama aplikasi ditutup. Aplikasi memuat ulang beranda ketika kembali aktif. Logout mencabut sesi melalui `/auth/logout`; jika jaringan gagal, pengguna tetap di aplikasi dan dapat mencoba logout lagi.

Struktur: `core/network` untuk transport/error, `features/auth/data` untuk penyimpanan, `features/auth/application` untuk siklus sesi, `features/dashboard/data` untuk kontrak data, dan `presentation` untuk UI. Dependency dapat diinjeksi untuk tes tanpa server dan tanpa platform storage.

Integrasi ini mencakup login, dashboard, profil, pengumuman, bookmark, dan chat dengan desain awal serta navigasi bawah. Data contoh pada halaman-halaman tersebut sudah diganti dengan API. Uji akses akun staff aktif, password salah, token dicabut, backend mati, dan logout dari perangkat target sebelum distribusi.

Profil memuat `/profile`, `/profile/sessions`, dan `/dashboard` (untuk outlet penugasan). Foto diambil dari endpoint tetap `/profile/avatar` memakai bearer, bukan token dalam URL. Tombol kamera memilih foto galeri, memeriksa format JPG/PNG/WEBP dan batas 5 MB, lalu mengirim multipart field `avatar`. Server tetap memvalidasi file. Jika API gagal, halaman menampilkan pesan dan tombol coba lagi; tarik ke bawah untuk memuat ulang. Form edit data, ubah password, dan pencabutan perangkat belum ditambahkan karena tampilan awal belum menyediakan aksi tersebut. Logout tetap mencabut sesi server.

Pengumuman memuat `/mobile/announcements`, memakai `q` untuk pencarian (debounce 350 ms), `outlet=global` untuk Umum, dan `outlet=mine` untuk Outlet saya. Server memfilter sebelum pagination. Tombol Muat lebih banyak memakai `before_id` dari `next_cursor`; pull to refresh memuat ulang halaman awal. Detail mengambil isi lengkap dari `/mobile/announcements/:id`, bukan ringkasan 240 karakter dari daftar. Respons terlambat dari pencarian lama diabaikan. Badge BARU tidak dibuat-buat karena backend belum menyediakan status baca pengumuman per pengguna.

Bookmark memakai `/chat/bookmarks`, pencarian `q` dengan debounce 350 ms, dan pagination cursor dari `next_cursor`. Daftar diurutkan server berdasarkan waktu penyimpanan; tanggal pada kartu adalah waktu pesan. Detail memakai isi lengkap pesan dari daftar. Tombol hapus memanggil `PUT /chat/conversations/:id/messages/:messageID/flags/star` dengan `enabled=false`, kemudian memuat ulang daftar. Jika request hapus gagal, item tetap ditampilkan. Pull to refresh memuat halaman pertama; respons pencarian lama diabaikan. Konten dan ID pengguna berasal dari sesi/API, tidak ada data contoh pada halaman ini.

## Chat

Lapisan `features/chat/data` menangani kontrak REST dan WebSocket; `application/conversation_controller.dart` menangani riwayat, deduplikasi, pesan pending/gagal, retry, serta bookmark/sematan. Tampilan tetap mengikuti desain awal.

- Daftar percakapan, kontak (pencarian server), unread dan presence memakai endpoint `/chat`. Kontak diambil bertahap melalui pencarian server (maksimal hasil mengikuti backend); bukan memuat seluruh staff sekaligus.
- Chat pribadi menampilkan divisi/departemen dan jabatan pada daftar percakapan. Baris informasi dapat memakai dua baris agar jabatan tidak langsung terpotong; data kosong diberi keterangan belum diisi. Grup tidak memakai informasi staff dari peer.
- Membuka kontak memanggil `/chat/direct`, lalu riwayat `/chat/conversations/:id/messages`. Pesan lebih lama memakai `before_id`, 50 pesan per halaman. Reconnect memulihkan gap yang lebih panjang dari satu halaman.
- Timeline memakai daftar lazy dengan arah terbalik: offset nol adalah pesan terbaru sehingga chat langsung terbuka di bawah. Pengiriman dari riwayat menggulir halus ke pesan terbaru. Saat membaca pesan lama, anchor pesan dipertahankan ketika event baru datang; memuat riwayat lama mempertahankan posisi pesan di layar. Ukuran placeholder foto disamakan dengan gambar agar pemuatan foto tidak membuat timeline melompat.
- Mendekati 180 piksel dari pesan tertua otomatis memuat halaman sebelumnya. Request riwayat diserialkan; bila gagal, pemuatan otomatis dihentikan sampai pengguna mencoba lagi. Retry memakai cursor pesan tertua yang sama. Anchor visual dipertahankan saat pesan lama ditambahkan (offset bisa dikoreksi untuk menjaga posisi layar), dan `has_more=false` menghentikan pengambilan berikutnya. Tombol Pesan lebih lama tetap tersedia sebagai alternatif.
- Kirim teks melalui HTTP POST pesan; UUID v4 dibuat sekali per pesan. Retry memakai UUID yang sama. Respons HTTP dan event WebSocket digabung berdasarkan ID pesan dan `client_message_id`.
- WebSocket memakai `mk-chat` dan `bearer.TOKEN` sebagai subprotocol di Chrome maupun native. Token tidak dimasukkan URL. Koneksi memeriksa sesi lewat REST sebelum handshake, reconnect dengan backoff hingga 32 detik, dan ditutup saat halaman/sesi berakhir. Saat ini daftar chat dan detail memakai koneksi masing-masing (maksimal dua dari alur normal ini).
- Marker baca dikirim setelah pesan terbaru tampil di percakapan yang aktif. Saat berada di latar belakang atau membuka info, pesan tidak otomatis ditandai dibaca. Centang satu berarti tersimpan, dua untuk marker baca lawan pada chat pribadi.
- Jam HH:mm berada di kanan baris terakhir gelembung bila ruang cukup, termasuk pesan masuk. Layout mengukur teks dan ukuran aksesibilitas agar jam tidak menimpa isi; baris tambahan dipakai hanya bila perlu. Pesan keluar memakai centang satu untuk tersimpan, lalu centang dua biru sesudah marker baca server. Tidak ada klaim delivered terpisah atau status baca grup yang belum disediakan backend.
- Balas, bintang, sematan, penerusan ke kontak, dan edit teks milik sendiri dalam dua menit memakai API. Batas izin/waktu tetap diperiksa server.
- Ketuk banner sematan untuk menuju pesan asli. Riwayat lama dimuat bila perlu, lalu navigasi berdasarkan indeks menangani pesan yang belum dirender oleh daftar lazy. Pesan tujuan disorot 1,6 detik. Tombol silang tetap khusus melepas sematan; pesan yang tidak tersedia atau gagal dimuat menampilkan pesan kegagalan.
- Foto/file dikirim multipart dengan batas klien 20 MB dan jenis JPG/PNG/WEBP/PDF/TXT/DOCX/XLSX; batas aktual server tetap berlaku. Foto dapat dipratinjau, dokumen diunduh lewat pemilih file. Unduhan dan avatar memakai header bearer pada route tetap.
- Pembuatan grup menggunakan anggota dari pencarian API, maksimal 99 anggota lain. Info grup memuat deskripsi/anggota asli serta media/tautan/dokumen. Tautan disalin saat diketuk.
- Push notification dan penyimpanan outbox offline belum termasuk. Pesan gagal yang belum tersimpan hanya bertahan selama halaman masih terbuka. Pengujian dua akun terhadap backend berjalan dan uji perangkat native tetap perlu dilakukan sebelum distribusi.
