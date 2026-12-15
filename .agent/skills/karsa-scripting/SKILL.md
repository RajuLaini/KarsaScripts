---
name: karsa-scripting
description: >-
  Guide and API reference for developing, validating, and packaging Lua 5.4
  scripts for the Karsa Android screen reader (Script API v8, sf.* namespace).
  Use whenever creating, editing, debugging, or reviewing Karsa scripts in this project.
---

# Karsa Lua 5.4 Scripting Skill

Panduan ringkas dan praktis untuk menulis skrip Lua 5.4 yang aman, ringan, dan patuh pada **Karsa Script API v8** (`sf.*`). Untuk spesifikasi lengkap seluruh fungsi, lihat [references/scripting-api-v8.md](./references/scripting-api-v8.md).

## 1. Lingkungan Eksekusi Lua di Karsa
- Mesin: **Lua 5.4** melalui LuaJava (hanya memuat kode teks Lua, bukan bytecode terkompilasi).
- Tersedia: fungsi dasar standar (`assert`, `error`, `ipairs`, `next`, `pairs`, `pcall`, `xpcall`, `print`, `type`, `tostring`, `tonumber`, `require`, `load`, dll.), `string`, `table`, `math`, `utf8`, `coroutine`, `os.time`, `os.clock`, `os.date`, `os.difftime`, `json` (`sf.json`), dan `sf`.
- **Dilarang / Tidak tersedia**: `io`, `debug`, `package`, `dofile`, `loadfile`, `os.execute`, `string.dump`, serta `setmetatable` dengan `__gc`.
- File tunggal `.lua` maksimal 1 MB; paket `.zip` maksimal 5 MB (200 file, `main.lua` + opsional `locales/`).

## 2. Aturan Ketat `local manifest`
`main.lua` wajib diawali `local manifest = { ... }` sebelum kode eksekusi. Karsa mem-parsing tabel ini **tanpa menjalankan skrip**:
- **Hanya literal polos**: teks, angka, `true`, `false`, `nil`, dan tabel polos.
- **Dilarang**: variabel, pemanggilan fungsi, operator `..`, atau mencampur elemen list dan record dalam satu tabel.
- Field wajib: `id` (huruf kecil, angka, `.`, `-`, `_`, maks 64 karakter), `name`, `author`, `minApiVersion`, `testedApiVersion`.
- Field umum lainnya: `version`, `description`, `homepage`, `apps`, `permissions`, `settings`, `rules`, `commands`, `navigation`, `onDemand`, `keepLoaded`.

## 3. Izin Minimal (`permissions`)
Selalu minta izin seminimal mungkin:
- `screen`: `sf.screen.*`, membaca detail item/node, `sf.app()` (untuk skrip semua app), `onFocus`, `onContentChange`, `onWindowChange`, `onAnnouncement`, `onClick`.
- `actions`: `item:click()`, `sf.screen.click()`, `sf.touch.*`, `sf.keys.type/press`.
- `speech`: `sf.speak()`, `sf.message()`, `sf.speech.stop()`, `sf.rules.*`, mengubah teks pada hook ucapan.
- `input`: perintah dengan `gesture`/`keys`/`menu`/`control` bawaan, `sf.bind`, `navigation`, `sf.commands.run`, `onActions`. *(Catatan API v6+: `commands` yang hanya berisi `id` dan `title` tidak memerlukan izin `input`!)*
- `system`, `clipboard`, `network`, `dialogs`, `notifications`, `events`, `passwords`, `java`: hanya dipakai jika benar-benar perlu (ditandai Karsa sebagai izin sensitif).
- **Tanpa izin apa pun**: `sf.playSound`, `sf.playTone`, `sf.vibrate`, `sf.storage`, `sf.settings`, `sf.setTimeout`, `sf.setInterval`, `sf.clock`, `sf.sleep`, `sf.log`, `print`, `json`, `sf.text`.

## 4. Query & Node Tree (API v6–v8)
- Selalu utamakan *view ID* (misal `'skip_ad_button'`) dan properti node (`visible = true`, `enabled = true`, `clickable = true`) sebelum mengandalkan teks.
- Jika memakai pencocokan regex lewat `matches`, ingat bahwa Karsa memakai **Java regular expression** (case-insensitive) dan tidak mengizinkan pengulangan/`|` di dalam grup berulang.
- Hindari memanggil `item:children()` di dalam hook cepat karena membuat snapshot JSON semua anak sekaligus; gunakan `item:find(...)` atau `item:parent()`.
- Hati-hati terhadap daftar feed (`results`, `section_list`) agar tombol atau judul video di feed tidak salah dianggap sebagai tombol aksi pemutar.

## 5. Hook, Batas Waktu, dan Ketahanan Error
- **Batas keras Karsa**:
  - Waktu muat & tiap pemanggilan hook/command: **2 detik** (untuk bagian non-wait).
  - Hook ucapan (`onFocus`, `onSpeech`, `onNotification`, `onAnnouncement`): total budget bersama **30 ms**.
  - Memori: **32 MB**.
  - **Auto-disable**: 5 error dalam 1 menit, atau 3 kali timeout dalam 5 menit akan mematikan skrip secara otomatis!
- **Praktik terbaik**:
  - Lakukan *debounce* pada `sf.onContentChange` (mis. 100–200 ms) agar pembaruan UI yang cepat tidak membanjiri Lua.
  - Bersihkan seluruh timer (`sf.clearTimer`) di `sf.onAppLeave` (dan saat fitur dimatikan di `sf.onSettingChange`).
  - Bungkus panggilan UI/screen (`sf.screen.find`, `item:click`, `sf.app`, `sf.speak`, `sf.playTone`) dengan `pcall` karena layar bisa berubah atau masuk ke layar Karsa kapan saja.
  - Untuk panggilan yang bisa menunggu (`sf.sleep`, `item:click()`, `sf.speak(..., { wait = true })`), pastikan hanya dijalankan di konteks *task* (command, timer, `sf.run`, `onAppEnter`, `onContentChange`, `onWindowChange`), bukan di dalam speech hook.

## 6. Debugging & Verifikasi di Perangkat
- Gunakan perintah *Setelan developer* bawaan Karsa di HP:
  - **Periksa item yang difokuskan** (*Inspect focused item*)
  - **Salin detail item** (*Copy item details*)
  - **Salin hierarki layar** (*Copy screen tree*)
- Gunakan `print(...)` atau `sf.log.info(...)` / `sf.log.warn(...)` untuk melihat jejak eksekusi di halaman **Log** skrip pada Setelan Karsa.
- Sebelum diserahkan kepada pengguna, lakukan pemeriksaan statis pada berkas `.lua` untuk memastikan struktur `manifest`, keseimbangan blok `function/if/for/while ... end`, serta tidak adanya API terlarang.
