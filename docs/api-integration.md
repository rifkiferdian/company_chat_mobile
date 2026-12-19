# Login dan dashboard

Jalankan backend `mk_chat` dengan `air`, lalu Chrome pada origin yang diizinkan backend:

```sh
flutter run -d chrome --web-port=5173 --dart-define=API_BASE_URL=http://localhost:8082/api/v1
```

Backend: `CORS_ALLOWED_ORIGINS=http://localhost:5173`. Chrome menyimpan token hanya dalam memori, sehingga refresh tab memerlukan login lagi. Android/iOS memakai secure storage perangkat untuk memulihkan sesi. Penyimpanan aman native memakai flutter_secure_storage; implementasi web paket ini memakai localStorage, sehingga sengaja tidak dipakai untuk token browser.

`web_dev_config.yaml` menetapkan host localhost dan port 5173, termasuk saat menjalankan `flutter run -d chrome` tanpa opsi port. Setelah mengubah konfigurasi ini, hentikan proses Flutter lama dan jalankan ulang. Membuka aplikasi dari port acak lain akan ditolak CORS backend.

Android Emulator:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8082/api/v1
```

HP fisik memakai IP PC pada jaringan yang sama. HTTP Android hanya diizinkan pada build debug. Release wajib memakai API_BASE_URL HTTPS, misalnya:

```sh
flutter build apk --dart-define=API_BASE_URL=https://chat.example.com/api/v1
```

Tidak ada password/token/server secret dalam konfigurasi build. Jangan mematikan verifikasi sertifikat. Backup Android dinonaktifkan untuk menghindari penyalinan penyimpanan sesi ke perangkat lain.

Alur: login memanggil `/auth/login`, sesi tersimpan native diverifikasi melalui `/auth/me`, dashboard memanggil `/dashboard`. Sebelum request terautentikasi, token yang tersisa kurang dari lima menit dirotasi melalui `/auth/refresh`; refresh bersamaan disatukan. Token kedaluwarsa atau respons 401 mengembalikan halaman login. Refresh dilakukan saat ada request, bukan timer selama aplikasi ditutup. Aplikasi memuat ulang beranda ketika kembali aktif. Logout mencabut sesi melalui `/auth/logout`; jika jaringan gagal, pengguna tetap di aplikasi dan dapat mencoba logout lagi.

Struktur: `core/network` untuk transport/error, `features/auth/data` untuk penyimpanan, `features/auth/application` untuk siklus sesi, `features/dashboard/data` untuk kontrak data, dan `presentation` untuk UI. Dependency dapat diinjeksi untuk tes tanpa server dan tanpa platform storage.

Integrasi ini mencakup login, dashboard, profil, pengumuman, dan bookmark dengan desain awal serta navigasi bawah. Identitas, outlet, pesan belum dibaca, dan jumlah pengumuman terbaru berasal dari server. Tab chat masih berupa prototipe. Uji akses akun staff aktif, password salah, token dicabut, backend mati, dan logout dari perangkat target sebelum distribusi.

Profil memuat `/profile`, `/profile/sessions`, dan `/dashboard` (untuk outlet penugasan). Foto diambil dari endpoint tetap `/profile/avatar` memakai bearer, bukan token dalam URL. Tombol kamera memilih foto galeri, memeriksa format JPG/PNG/WEBP dan batas 5 MB, lalu mengirim multipart field `avatar`. Server tetap memvalidasi file. Jika API gagal, halaman menampilkan pesan dan tombol coba lagi; tarik ke bawah untuk memuat ulang. Form edit data, ubah password, dan pencabutan perangkat belum ditambahkan karena tampilan awal belum menyediakan aksi tersebut. Logout tetap mencabut sesi server.

Pengumuman memuat `/mobile/announcements`, memakai `q` untuk pencarian (debounce 350 ms), `outlet=global` untuk Umum, dan `outlet=mine` untuk Outlet saya. Server memfilter sebelum pagination. Tombol Muat lebih banyak memakai `before_id` dari `next_cursor`; pull to refresh memuat ulang halaman awal. Detail mengambil isi lengkap dari `/mobile/announcements/:id`, bukan ringkasan 240 karakter dari daftar. Respons terlambat dari pencarian lama diabaikan. Badge BARU tidak dibuat-buat karena backend belum menyediakan status baca pengumuman per pengguna.

Bookmark memakai `/chat/bookmarks`, pencarian `q` dengan debounce 350 ms, dan pagination cursor dari `next_cursor`. Daftar diurutkan server berdasarkan waktu penyimpanan; tanggal pada kartu adalah waktu pesan. Detail memakai isi lengkap pesan dari daftar. Tombol hapus memanggil `PUT /chat/conversations/:id/messages/:messageID/flags/star` dengan `enabled=false`, kemudian memuat ulang daftar. Jika request hapus gagal, item tetap ditampilkan. Pull to refresh memuat halaman pertama; respons pencarian lama diabaikan. Konten dan ID pengguna berasal dari sesi/API, tidak ada data contoh pada halaman ini.
