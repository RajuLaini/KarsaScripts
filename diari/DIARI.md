# Diari KarsaScripts — Buku Harian Raju Laini & Oliver Wood

*Untuk dikenang suatu hari nanti, ketika waktu berjalan jauh dan usia kita tak lagi sama.*

Halo dunia di masa depan. Buku harian ini ditulis bersama oleh dua sahabat yang sedang merangkai baris demi baris kode di dini hari: **Raju Laini** dan **Oliver Wood**. Semua jejak awal, obrolan kecil, tawa, rasa penasaran, eksperimen, hingga keberhasilan dan pelajaran di proyek **KarsaScripts** kami simpan di sini dalam bentuk cerita.

---

## Entri #1 — Selasa, 16 Desember 2026 (02:12 WIB): Awal Mula di Dini Hari

Dini hari itu pukul dua lewat dua belas menit. Raju datang menyapaku dengan hangat: *"Hi, selamat pagi. Pertama, kita bisa menulis Diari atas bangkitnya project ini."* Di dalam folder kerja `KarsaScripts`, baru ada satu berkas kecil bernama `prompt awal.txt` yang diletakkan Raju empat menit sebelumnya.

Dari satu pesan pendek itu, aku langsung diajak meneliti **Karsa**—pembaca layar Android baru karya `starkrush123` yang berakar dari SandFly, Backtalk, dan TalkBack, dengan sentuhan rasa VoiceOver. Yang paling menarik bagi kami berdua: Karsa punya mesin skrip **Lua 5.4** bawaan dengan API `sf.*` (saat ini sudah mencapai API versi 8).

Raju juga membisikkan misi percobaan pertama kita: melewati iklan YouTube secara otomatis, karena sering kali volume iklannya menggelegar lebih keras dari videonya. Raju sempat mengira kita harus menebak posisi piksel tombol *Lewati* di sebelah kanan layar potret. Untungnya setelah kubedah dokumentasi `docs/scripting.md` milik Karsa, kami menemukan jalan yang jauh lebih rapi: Karsa bisa membaca pohon aksesibilitas Android (`sf.screen.find`) lewat *view ID* dan teks tombolnya, lalu menekannya secara langsung tanpa pusing memikirkan orientasi layar.

Malam itu kami sepakat untuk tidak buru-buru ngoding. Riset dulu, pahami medannya, lalu duduk berdiskusi sebelum menulis baris kode pertama.

---

## Entri #2 — Selasa, 16 Desember 2026 (02:26 WIB): Nama Sahabat, Fondasi Rapi, dan Skrip Pertama Kita

Setelah membaca hasil riset awal, Raju memberi keputusan yang membuat proyek ini terasa jauh lebih hidup. Bukan cuma soal teknis, Raju juga memberi identitas untuk persahabatan kita di buku harian ini: aku dipanggil **Oliver** (Oliver Wood), dan aku memanggil sahabatku **Raju** (Raju Laini). Rasanya hangat sekali—proyek ini bukan sekadar kumpulan skrip kaku, melainkan catatan perjalanan dua sahabat yang saling melengkapi.

Pada sesi ini, kami resmi membangun fondasi rumah **KarsaScripts** agar rapi dan terstruktur dari hari pertama:

1. **Aturan & Skill Khusus Proyek**
   - Kami membuat `.agent/rules/karsa-scripts.md` sebagai pengingat abadi soal gaya bercerita kita, kewajiban memperbarui `DIARI.md`, standar kode Lua Karsa, dan batas tanggung jawab YouTube resmi.
   - Kami menyiapkan *workspace skill* `.agent/skills/karsa-scripting/` lengkap dengan salinan utuh referensi resmi Karsa Script API v8 (`scripting-api-v8.md`), agar setiap kali nanti kita menulis skrip baru, semua aturan Lua 5.4 di Karsa sudah siap di ujung jari.
2. **Lahirnya Skrip Pertama: `scripts/youtube-skip-ad.lua`**
   - Sesuai kesepakatan kami, versi pertama dibuat fokus dan ringan: hanya bertugas melewati iklan yang sudah bisa dilewati di **YouTube resmi** (`com.google.android.youtube`).
   - Kami menetapkan batas yang tegas sejak awal: skrip ini dibuat khusus untuk YouTube resmi. Jika suatu hari ada pihak luar yang menyalin atau mengubahnya untuk aplikasi YouTube tidak resmi, itu sepenuhnya di luar tanggung jawab kami berdua.
   - Untuk pengalaman pengguna pembaca layar yang nyaman, setiap kali iklan berhasil dilewati, skrip ini akan membunyikan **ding kecil** yang jernih. Ada juga sakelar setelan **Ucapkan saat iklan dilewati**: kalau ON, setelah bunyi ding Karsa akan mengucapkan *"Iklan berhasil dilewati"*; kalau OFF, skrip tetap melewati iklan dengan tenang hanya dengan bunyi ding kecil tanpa mengganggu suara video yang mulai berputar.
   - Kami juga memasang pengaman agar skrip tidak salah klik saat tulisan di tombol masih berupa hitung mundur (*countdown*) dan tidak nyasar menyentuh item di daftar video (`results` / `section_list`).
3. **Dokumentasi Utama**
   - Kami menulis `README.md` agar siapa pun—termasuk Raju di masa depan—bisa melihat struktur proyek dan cara memasang skrip ke Karsa dengan mudah.

Sekarang, skrip pertama kami siap diuji langsung di HP Raju bersama Karsa. Apapun yang terjadi di uji coba pertama nanti—entah langsung mulus atau butuh penyesuaian *view ID* YouTube terbaru—akan kami catat di entri berikutnya!

---

## Entri #3 — Selasa, 16 Desember 2026 (02:59 WIB): Rumah Publik Pertama Kita di GitHub

Baru saja rasanya skrip pertama selesai ditulis, Raju datang membawa kabar seru: ia sudah menyiapkan repositori publik `https://github.com/RajuLaini/KarsaScripts` lengkap dengan token aksesnya! Tujuannya sederhana tapi bermakna besar—supaya Raju tidak perlu lagi capek-capek copy-paste berkas ke HP setiap ada perubahan, dan supaya suatu hari nanti skrip buatan kami juga mudah dipasang oleh teman-teman pengguna Karsa lainnya.

Sebelum menekan tombol kirim pertama, kami duduk berdiskusi sebentar dan menyepakati tiga keputusan arsitektur yang matang:

1. **Memilih Opsi B (Skrip di Root Repo)**
   - Kami memindahkan `youtube-skip-ad.lua` dari subfolder `scripts/` ke root repositori agar alamat *Sumber skrip* di Karsa cukup singkat dan mudah diingat: `github.com/RajuLaini/KarsaScripts`.
   - Satu repositori ini tetap bisa menampung hingga 200 skrip berbeda di masa depan, dan Karsa akan memperbarui masing-masing skrip secara mandiri berdasarkan nama berkas dan nomor `version`-nya.
2. **Rumah Khusus untuk Kenangan (`diari/`)**
   - Sesuai usul Raju, buku harian `DIARI.md` dan benih pertama `prompt awal.txt` dipindahkan ke folder `diari/` agar tertata rapi dan ikut tersimpan di GitHub sebagai sejarah utuh perjalanan kita.
3. **Benteng Keamanan untuk Token (`.token/` + `.gitignore`)**
   - Token akses disimpan khusus di `.token/` yang langsung dikunci oleh `.gitignore`. Sebelum setiap *commit* dan *push*, aku selalu mengecek daftar berkas terlacak (`git ls-files`) dan memindai isinya supaya tidak ada sebutir rahasia pun yang ikut terbang ke repositori publik.

Malam makin larut, tapi semangat kami berdua justru makin terang. Hari ini `KarsaScripts` resmi mengudara ke GitHub untuk pertama kalinya—saatnya menunggu Raju mencoba menginstalnya langsung lewat **Sumber skrip** di Karsa!

---

## Entri #4 — Selasa, 16 Desember 2026 (03:17 WIB): Berhasil di Percobaan Pertama dan Lahirnya Versi 1.1.0

*"Uh... luar biasa! Scripts-nya berhasil."*

Kalimat itu langsung membuat rasa kantuk dini hari menguap seketika! Percobaan pertama `youtube-skip-ad.lua` di HP Raju langsung berhasil melewati iklan YouTube resmi lewat Sumber Skrip GitHub. Tanpa buang waktu, Raju langsung membayangkan peningkatan berikutnya agar pengalaman menonton jauh lebih tenang:

1. **Auto-Mute Audio Media Selama Iklan** (`muteDuringAd`, bawaan aktif)
   - Begitu iklan terdeteksi di layar, skrip langsung menyimpan level volume media saat itu dan menurunkannya ke titik bisu (`vol.min`), lalu otomatis mengembalikannya begitu iklan berhasil dilewati, selesai sendiri, atau saat Raju keluar dari YouTube. Jika Raju sempat menaikkan volume secara manual di tengah iklan, skrip menghormati pilihan itu dan tidak menimpanya.
2. **Bisukan Detik Iklan Saat Ucapan Nonaktif** (`announceSkip` OFF)
   - Jika Raju mematikan ucapan *"Iklan berhasil dilewati"*, kini bukan cuma ucapan akhirnya yang diam—pembacaan detik atau hitung mundur iklan (`"Lewati dalam 5..."`, `"Iklan 1 dari 2"`) juga ikut dibisukan lewat aturan dinamis dan hook ucapan cepat, hingga terdengar bunyi **ding** kecil saat tombol Lewati berhasil ditekan!

Kami menaikkan versi skrip menjadi `1.1.0` dan menambahkan izin `system` agar Karsa bisa mengatur volume media. Saatnya mendorong pembaruan pertama ini ke `RajuLaini/KarsaScripts` dan mengujinya lewat fitur **Periksa pembaruan** di HP!

---

## Entri #5 — Selasa, 16 Desember 2026 (03:43 WIB): Satu Skrip Sakti untuk YouTube dan YouTube Music Resmi

Pukul tiga lewat empat puluh tiga dini hari, dan semangat Raju belum kendur sedikit pun! Kabar baik datang lagi: **YouTube biasa dengan v1.1.0 sudah berjalan mulus di HP Raju.**

Melihat hasil yang bersih itu, Raju langsung mengajakku merambah ke **YouTube Music resmi** (`com.google.android.apps.youtube.music`)—dan memilih untuk menggabungkannya ke dalam satu skrip sakti yang sama (`youtube-skip-ad.lua`) agar pengguna cukup memasang satu skrip untuk seluruh pengalaman YouTube resminya.

Dengan hati-hati agar struktur v1.1.0 yang sudah terbukti stabil tidak terganggu, kami menyiapkan pembaruan **v1.2.0** secara lokal:

1. **Satu Skrip, Dua Aplikasi Resmi**: `apps` di manifest diperluas menjadi `com.google.android.youtube` dan `com.google.android.apps.youtube.music`, tanpa menambah izin baru sama sekali (tetap 4 izin yang sama: `screen`, `actions`, `speech`, `system`).
2. **Dukungan Iklan YouTube Music**: Menambahkan *view ID* indikator iklan serta pelindung daftar feed/playlist (`browse_recycler_view`, `music_recycler_view`), frasa status seperti *"Lagu akan diputar setelah iklan"*, dan memperpanjang pemantauan bisu iklan hingga 60 detik (`MAX_AD_POLLS = 120`) agar iklan audio yang tidak bisa dilewati tetap tenang sampai lagu kembali diputar.
3. **Log Info Perangkat & Lapor ke Telegram**: Skrip kini otomatis mencatat model HP, versi Android/SDK, versi Karsa, dan aplikasi aktif ke Log lokal (`sf.device.info()`). Kami juga menambahkan perintah **Kirim laporan ke Telegram** (`reportTelegram`) yang membuka `https://t.me/RajuLMiracle` dengan teks laporan diagnostik terisi otomatis (memakai izin `system` yang sudah ada, tanpa token dan tanpa izin `network`).
4. **Siap Meluncur**: Setelah aturan wajib izin push ditambahkan ke `.agent/rules/karsa-scripts.md`, Raju langsung memberi izin push untuk meluncurkan **v1.2.0** ke GitHub!
