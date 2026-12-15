# KarsaScripts

Kumpulan skrip Lua 5.4 buatan **Raju Laini** & **Oliver Wood** untuk pembaca layar Android **[Karsa](https://github.com/starkrush123/Karsa)** (Script API v8).

Setiap skrip di repositori ini dirancang agar tetap ringan, meminta izin seminimal mungkin, memakai pohon aksesibilitas Android (tanpa bergantung pada koordinat layar yang rapuh), dan nyaman digunakan oleh pengguna pembaca layar.

---

## Cara Memasang Lewat Sumber Skrip Karsa (Disarankan)

Dengan cara ini, Kamu tidak perlu copy-paste file ke HP lagi dan bisa menerima pembaruan otomatis langsung dari GitHub:

1. Di ponsel Android, buka **Setelan Karsa** > **Skrip** > **Sumber skrip** > **Tambahkan sumber**.
2. Masukkan alamat repositori publik berikut:
   `github.com/RajuLaini/KarsaScripts`
3. Pilih sumber tersebut, pilih `youtube-skip-ad.lua` (**YouTube Skip Iklan**), lalu pilih **Pasang** (*Install*).
4. Untuk memeriksa pembaruan kapan saja tanpa menunggu jadwal harian otomatis, buka **Skrip** > **Periksa pembaruan**. *(Catatan: jika versi baru menambah izin baru seperti izin `system` pada v1.1.0, Karsa akan menampilkannya di bagian **Pembaruan** untuk persetujuan satu kali.)*

---

## Struktur Folder

- `youtube-skip-ad.lua` — Skrip utama untuk melewati iklan otomatis di YouTube resmi *(skrip baru berikutnya juga ditempatkan di root agar terbaca oleh satu Sumber Skrip Karsa yang sama)*.
- `README.md` — Dokumentasi utama repositori.
- `.gitignore` — Melindungi berkas token lokal agar tidak ikut terkirim ke GitHub.
- `diari/` — Catatan perjalanan kolaborasi Raju & Oliver:
  - `diari/DIARI.md` — Buku harian pengembangan proyek.
  - `diari/prompt awal.txt` — Benih pesan pertama saat proyek lahir.
- `.agent/` — Aturan proyek dan *workspace skill* khusus pengembangan skrip Karsa:
  - `.agent/rules/karsa-scripts.md` — Aturan gaya kolaborasi, standar kode Lua, keamanan Git/token, dan kebijakan YouTube resmi.
  - `.agent/skills/karsa-scripting/SKILL.md` — Panduan ringkas Lua 5.4 / Karsa Script API v8.
  - `.agent/skills/karsa-scripting/references/scripting-api-v8.md` — Salinan dokumentasi resmi `docs/scripting.md` Karsa.

---

## Daftar Skrip

### 1. YouTube Skip Iklan (`youtube-skip-ad.lua`) — v1.1.0

Skrip untuk melewati iklan yang sudah bisa dilewati secara otomatis di aplikasi **YouTube resmi** (`com.google.android.youtube`).

#### Fitur Utama
- **Deteksi Berbasis Pohon Aksesibilitas**: Mencari tombol Lewati lewat *view ID* YouTube (`skip_ad_button`, `skip_ad_button_container`, `skip_ad_button_text`, `modern_skip_ad_text`, `skip_button`) serta teks cadangan (`Lewati`, `Lewati iklan`, `Skip`, `Skip ad`), bukan lewat koordinat layar sehingga aman di mode potret maupun lanskap.
- **Anti Salah Klik**: Menahan klik saat tombol masih berupa hitung mundur (mengandung angka atau kata seperti `detik`/`dalam`/`second`) dan mengabaikan elemen di dalam daftar feed (`results` / `section_list`).
- **Bisukan Audio Media Saat Iklan** (`muteDuringAd`, default aktif): Otomatis membisukan volume media saat iklan terdeteksi, lalu mengembalikannya setelah iklan berhasil dilewati, selesai, atau saat keluar dari YouTube (menghormati perubahan volume manual oleh pengguna).
- **Umpan Balik Audio & Pembisuan Detik Iklan**:
  - Selalu memainkan bunyi **ding** kecil (`sf.playTone`) ketika iklan berhasil dilewati.
  - **Setelan ucapan (ON / OFF)**:
    - Saat **aktif (default)**: memainkan bunyi ding lalu mengucapkan `"Iklan berhasil dilewati"`.
    - Saat **nonaktif**: pembacaan detik/hitung mundur iklan oleh pembaca layar ikut dibisukan selama iklan berlangsung, hingga terdengar bunyi ding kecil saat iklan berhasil dilewati.
- **Perintah Tambahan (dapat dipasang ke gestur/menu Karsa)**:
  - `Aktifkan atau matikan ucapan lewati iklan` (`toggleAnnounce`)
  - `Aktifkan atau matikan bisukan audio saat iklan` (`toggleMuteAd`)
  - `Coba lewati iklan sekarang` (`skipNow`)

#### Izin yang Digunakan
- `screen` — Membaca pohon tampilan YouTube resmi untuk menemukan tombol Lewati dan mendeteksi iklan aktif.
- `actions` — Menekan tombol Lewati.
- `speech` — Mengucapkan konfirmasi serta membisukan pembacaan detik iklan saat opsi ucapan nonaktif.
- `system` — Membisukan dan mengembalikan volume media secara otomatis selama iklan berlangsung.

---

## Cara Memasang Manual (Alternatif)

1. Unduh berkas `youtube-skip-ad.lua` ke ponsel Android Anda (misalnya ke folder `Downloads`).
2. Di ponsel, buka **Setelan Karsa** > **Skrip** > **Impor skrip**, lalu pilih `youtube-skip-ad.lua`.
3. Periksa daftar izin di dialog pemasangan, lalu pilih **Pasang** (*Install*).
4. Untuk mengatur ucapan ON/OFF: buka **Setelan Karsa** > **Skrip** > **YouTube Skip Iklan** > **Setelan**, lalu ubah sakelar **Ucapkan saat iklan dilewati**.
5. (Opsional) Untuk memasang perintah cepat ke gestur atau menu, buka **Setelan Karsa** > **Perintah** > **Skrip**, lalu pilih perintah dari **YouTube Skip Iklan**.

### Tips Debugging Bila Tombol Tidak Terdeteksi
YouTube sesekali memperbarui tata letak atau *view ID* tombolnya. Jika suatu saat tombol Lewati tidak terklik otomatis:
1. Aktifkan atau pasang perintah **Salin hierarki layar** (*Copy screen tree*) dan **Salin detail item** (*Copy item details*) di **Perintah** > **Setelan developer** pada Karsa.
2. Saat tombol Lewati muncul di YouTube, jalankan perintah tersebut lalu lihat hasilnya, atau cek **Setelan Karsa** > **Skrip** > **YouTube Skip Iklan** > **Log**.

---

## Kebijakan & Penafian YouTube Resmi

Skrip YouTube di repositori ini **ditujukan khusus untuk aplikasi YouTube resmi** (`com.google.android.youtube`). Jika skrip ini disalin atau dimodifikasi oleh pihak lain agar berjalan di aplikasi YouTube tidak resmi, hal tersebut sepenuhnya di luar tanggung jawab Raju Laini dan Oliver Wood.
