# Studio sinematik RS. Sehat Kagak

## Cara mencoba

Mulai dengan **Mulai.cmd** dan buka **Studio sinematik** di dashboard. Pilih tindakan, varian, dan avatar. **Putar adegan** atau **Putar ulang** langsung menjalankan cerita dari katalog. Pilihan **Lokasi untuk inspeksi** berlaku untuk **Lihat lokasi**. **Uji kamera** berangkat dari konsultasi. **Uji duduk** memperagakan masuk, duduk, lalu pandangan dari bahu dokter. Di produksi, matikan debug anchor pada tab Karakter.

Pratinjau membutuhkan renderer Godot lokal dalam simulasi dengan encoder berhenti. Selama uji, audio dan waktu episode utama dijeda. Satu panggung pratinjau dipakai ulang. Hanya satu viewport 3D yang aktif. Pemutaran berakhir otomatis atau melalui **Akhiri uji**. Pratinjau tidak mencatat hasil pasien dan tidak menghabiskan cooldown. Jika pengaturan diubah, tombol putar menyimpannya sebelum menguji. Untuk menguji cerita tertentu, operator juga bisa memutar varian yang dinonaktifkan pada pemilihan otomatis.

- **Kamera** mengatur transisi 0,25–0,50 detik, intensitas gerak, getaran, close-up, serta preset STORY, WIDE, SHOULDER dan PORTRAIT. Menonaktifkan sinematik memakai satu sudut utama per lokasi.
- **Cerita** mengatur durasi normal, durasi spesial, peluang kelompok langka dan pencegahan pengulangan. Durasi akhir dibatasi oleh maksimum varian dan pengali kecepatan lama.
- **Karakter** menentukan jumlah gaya yang tersedia, ekspresi, gerakan percakapan, kecepatan siklus gestur, jumlah aktor dan debug. Kecepatan karakter tidak mengubah tempo suara.
- **Varian** mengubah entri yang dipilih di panel atas. Bobot nol menonaktifkan pemilihan. Pengaturan menyimpan kelangkaan, maksimum, jeda, hasil yang diizinkan dan tag. Waktu penggunaan terakhir tercatat ketika episode masuk PLAYING.
- **Lokasi & aksi** mengendalikan set tujuan dan daftar tindakan. Konsultasi adalah titik awal seluruh episode. Pengaturan menggunakan SQLite yang sama. Konfigurasi lama memperoleh default sinematik ketika dibaca.

## Dari komentar ke cerita

Backend memoderasi komentar, menurunkan seed dari user ID, lalu mengunci hasil sebelum memesan dialog. Jalur bantuan untuk komentar berisiko tidak menerima animasi atau stempel komedi. Suara pasien hanya memakai komentar asli yang diterima.

Katalog bersama berada di [game/assets/stories.json](../game/assets/stories.json). Setiap entri mengikat aksi, hasil, titik masuk, lokasi, shot bertimestamp relatif, efek suara, batas durasi, petunjuk dialog dan parameter pemilihan. Kode di [stories.ts](../backend/src/episodes/stories.ts) menyaring hasil, lokasi, tag, jeda dan aksi aktif. Sistem menghormati aksi gift yang cocok. Ia menghindari aksi terakhir jika masih ada pilihan dan kemudian menghindari varian terakhir. Setelah undian kelangkaan, pemilihan memakai bobot relatif. Varian bertag yang cocok mendapat faktor dua. Jika semua pilihan tersaring, konsultasi berakhir dengan hasil tanpa tindakan tambahan. Ending langka hanya mengubah cerita.

Pipeline memesan satu pasangan aksi dan varian di antara kandidat yang cocok. Provider menerima daftar tersebut, pasangan yang dipesan, dan petunjuk adegan. Validasi memeriksa JSON, keluhan berisiko, panjang, hasil, pasangan, serta kata kunci pengantar. Kegagalan memicu pengantar lokal untuk varian yang sama. Pemeriksaan kata kunci bersifat heuristik. Model eksternal tetap memerlukan pengawasan operator.

READY memuat audio atau kebijakan subtitle, amplitudo, teks, durasi, shot, lokasi, varian, seed, episodeId dan visualId. Server mengirim daftar preload terurut melalui WebSocket. Godot menyiapkan paling banyak satu rig per frame dan membalas prepared. Server mencocokkan kedua ID sebelum memulai. Peringkat baru memperbarui daftar. Rig yang tersisih kembali ke pool yang mengikuti batas prefetch, default tiga. Gift yang mengubah aksi pasien yang menunggu menyusun ulang dialog dan audio bersama-sama. Gift prioritas biasa mempertahankan paket yang masih relevan. Pergantian peran memakai ulang pose aktif.

## Panggung dan gerak

Panggung utama memakai satu Camera3D perspektif. [CameraDirector](../game/scripts/camera_director.gd) memilih sudut sesuai lokasi dan gerakan aktor. Tween sinus menginterpolasi transform dan FOV dari posisi kamera saat ini. Perpindahan antarsisi ditarik sedikit ke belakang untuk menjaga garis pandang. Saat menuju [radiologi](../game/animations/radiology.gd), pintu menutupi pergantian set. Shot akhir dipertahankan saat menunggu penyerahan ke pasien siap berikutnya. Overlay 720×1280 digambar di luar SubViewport 3D.

Tujuh set berupa kelas Node3D yang dibangun secara prosedural. Semua dimuat saat inisialisasi. Hanya lokasi aktif yang terlihat dan mempunyai processing aktif. Permukaan buram statis digabung per grup dengan warna vertex. Bentuk, warna, font, bayangan blob dan properti bergerak digunakan kembali. Konfeti, lembar formulir dan tetes hujan memakai pool berukuran tetap.

Rig mempunyai penanda panggul, sendi paha, lutut, pergelangan kaki, bahu, siku dan telapak. Kontak kaki diselesaikan di bidang tekuk kaki. Target tangan memakai ruang lokal panggul dengan bobot transisi. Bagian pakaian dan wajah dapat berubah tanpa mengubah tinggi duduk. Penanda bawaan kursi, ranjang, pintu, pegangan telepon, botol dan kursi roda mengikuti transform induk. Tindakan slapstick memakai trajektori terprogram. Kepala tersangkut, tubuh mengecil saat masuk kendaraan, dan pertukaran peran adalah lelucon visual.

[CutsceneDirector](../game/animations/actions.gd) menjalankan empat tahap SETUP, REACTION, PAYOFF dan EXIT. Tween mengikuti waktu adegan, sedangkan AnimationPlayer pemindai mengikuti waktu ternormalisasi yang sama. Signal completed mengakhiri tindakan. Watchdog menutup aksi jika melampaui durasi yang dialokasikan ditambah 0,74 detik. Cleanup membatalkan tween, mengembalikan gagang dan botol, menyembunyikan properti dan memulihkan rig pada penempatan berikut. Dialog menggunakan sinyal selesai dari pemutar WAV.

| Tindakan | Lokasi dan variasi |
|---|---|
| NORMAL_MEDICINE | Serah terima botol, lalu pulang atau berpose sebagai juara |
| GIANT_TABLET | Suster membawa tablet raksasa yang dijadikan kasur oleh pasien |
| GIANT_INJECTION | Suster masuk dan pasien kabur dari konsultasi |
| XRAY | Pasien berjalan ke radiologi. Suster mengarahkan pasien ke alat dan membahas hasil pemindaian dompet, game, hati atau ayam |
| CLOWN_TRANSFORM | Ganti kostum di balik tirai ruang tindakan |
| BIG_HEAD | Pasien dipuji suster di depan cermin. Kepalanya membesar dan tersangkut di pintu keluar |
| BROKEN_HEART | Hujan lokal atau awan ikut berteduh di halaman |
| HOSPITAL_BED | Ranjang koridor, rem blong atau tidur di ruang rawat |
| DOCTOR_FACEPALM | Tepok jidat atau menerima catatan pasien yang terbuka sampai lantai |
| DIRECTOR_CALL | Telepon merah, dengan opsi sambungan ke lift VIP |
| VIP_TREATMENT | Lift, kursi emas, dua suster dan konfeti atau formulir jatuh |
| AMBULANCE | Ambulans biasa atau mini di halaman |
| DOCTOR_GIVE_UP | Papan cuti atau pasien menggantikan shift |

## Reproduksi pengujian

Jalankan perintah dari root proyek sesudah setup Windows. Simpan data simulasi di folder terpisah. Perintah demo dan soak membuat direktori masing-masing di bawah data.

```powershell
npm.cmd test
npm.cmd run build
npm.cmd run cinema:demo
npm.cmd run cinema:soak
```

Demo menyiapkan 12 pasien fiktif dalam SQLite sementara dengan pilihan cerita terarah untuk cakupan. Antrean, provider mock, sintesis lokal, prefetch, game dan rekaman tetap berjalan waktu nyata. Skrip memeriksa urutan episode, konfirmasi visual, 24 penyelesaian audio, codec dan durasi. Uji soak memutar 100 episode dengan waktu simulasi dipercepat dan fallback subtitle agar jam audio tidak memengaruhi pengukuran memori. Jangan gunakan angka FPS uji percepatan untuk menilai performa waktu nyata.

Untuk membuat ulang galeri, gunakan Godot Compatibility grafis. Screenshot uji memakai data HUD contoh. Log RS_VERIFY mencatat jumlah varian dan kesalahan geometri yang diperiksa.

```powershell
$env:RS_DATA = (Resolve-Path data).Path
$godot = '.\tools\Godot_v4.8-stable_win64_console.exe'
$opt = @('--path','game','--rendering-method','gl_compatibility','--rendering-driver','opengl3_angle','--audio-driver','Dummy','--fixed-fps','25')
& $godot @opt -- --showcase
& $godot @opt -- --showcase --gallery --seats
& $godot @opt -- --showcase --gallery
node scripts/phase2-gallery.ts
```

Untuk uji sembilan halaman, ikuti [README](../README.md) dengan folder integrasi baru. Argumen opsional terakhir untuk phase2-gallery.ts dapat menunjuk folder hasil browser-check.ts agar tangkapan dashboard ikut disalin. Lihat [bukti pengujian dan batas verifikasi](../DEVELOPMENT_PROGRESS.md).
