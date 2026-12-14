# Catatan implementasi

## Phase 2 · 13 Desember 2026

Versi awal tersedia pada branch lokal `checkpoint/pre-cinematic-35ad128` di commit `35ad128`. Implementasi berlanjut di proyek yang sama. [Panduan teknis dan reproduksi](docs/CINEMATIC.md) memuat alur dari komentar sampai pemutaran, konfigurasi, kontrol, katalog dan cara menjalankan uji.

### Audit awal dan perubahan

Saya memeriksa scene utama, skrip pembangun set, rig, animasi, overlay, pemrosesan audio, koneksi game, konfigurasi dan dashboard serta frame dari [demo awal](data/demo.mp4). Tidak ada video referensi HRD di workspace.

| Masalah awal | Penanganan |
|---|---|
| Dinding dekat meja, lantai terhalang panel dan tanda RS ganda | Dinding belakang berpindah dari sekitar z −2 ke −4. Area konsultasi diputar terhadap meja dan jalur masuk dipisahkan. Panel menyesuaikan panjang teks. |
| Dua kursi menghadap penonton dan paha menembus bantalan | Titik duduk lokal, kursi bergeser, kaki bersegmen, lengan dan telapak terarah, blend berjalan ke duduk. Bentuk wajah dan pakaian memakai panggul yang sama. |
| Empat kamera ortografis, lawan bicara disembunyikan, kamera kembali ke wide setiap state | Satu rig perspektif per panggung, 19 target, interpolasi posisi, rotasi dan FOV, komposisi bahu serta tracking. |
| Properti muncul di satu lokasi tanpa konteks | Tujuh set, 12 tindakan dan 26 varian. Setup, reaksi, punchline dan keluar dikendalikan timeline. Properti serta efek ringan dipakai kembali. |
| Pilihan rambut dan baju terbatas, tubuh hampir statis | 18 gaya dari seed pengguna, aksesori dan proporsi kepala modular, tatapan, kedip, gestur, catatan dokter dan gerak bibir berbasis audio. |
| Aksi gift dapat berbeda dengan dialog yang sudah siap | Pemilihan hasil dan cerita di backend, validasi pasangan dan petunjuk dialog, pemesanan varian bersama prefetch, antrean persiapan visual terpisah dan konfirmasi ID oleh Godot. |
| Uji aksi sebelumnya menambah pasien | Studio sinematik dapat memutar adegan terisolasi, menguji posisi, mengubah parameter, menyimpan preferensi dan melihat waktu frame. |

### Bukti visual

- [Sebelum dan sesudah](docs/preview/phase2/comparison.png), [enam sudut kamera](docs/preview/phase2/cameras.png), [18 gaya avatar](docs/preview/phase2/avatars.png), [12 tindakan](docs/preview/phase2/stories.png).
- [Studio sinematik](docs/preview/phase2/cinema.png), [visualisasi Marker3D](docs/preview/phase2/anchors.png) dan [tampilan ponsel](docs/preview/phase2/cinema-mobile.png).
- [Demo 12 episode](data/phase2-demo.mp4) tersimpan secara lokal di luar Git. Godot merender sesi antrean dengan dialog mock dan eSpeak NG. Urutan pasien dan varian diatur di database uji untuk memastikan cakupan. Seluruh dialog dan gerak dimainkan waktu nyata. FFprobe membaca H.264 720×1280, 3.658 frame selama 146,320 detik dan AAC selama 146,286 detik.
- Perkiraan waktu aksi pada MP4 mengikuti jam audio. Lihat sekitar detik 10 untuk serah terima, 21 untuk ambulans, 35 untuk ranjang tanpa rem, 47 untuk lift VIP, 61 untuk awan ikut berteduh, 73 untuk dompet, 85 untuk kostum badut, 97 untuk telepon, 110 untuk kepala jumbo, 120 untuk cuti, 132 untuk suster dan 143 untuk tepok jidat. Adegan rawat inap terpisah juga masuk pengujian galeri.
- Saat memeriksa rekaman pertama ditemukan skala direktur berubah ketika menerima peran. Pembaruan penampilan sekarang mempertahankan transform peran. Demo direkam ulang sesudah perbaikan. Pemeriksaan FFmpeg pada seluruh MP4 hasil akhir yang diperkecil ke 160×284 tidak menemukan segmen hitam pada ambang 94% piksel gelap selama 20 ms. Detektor frame diam 0,7 detik hanya menandai 0,84 detik pembuka. Pemeriksaan sampel transisi memperlihatkan kedua tokoh tetap dalam dunia saat sudut pandang berubah.

### Demo lengkap 26 adegan · 13 Desember 2026

Rekaman tambahan memakai antrean simulasi terpisah dengan urutan cerita yang ditentukan untuk mencakup 26 varian, 12 tindakan, tujuh lokasi dan 18 gaya pasien. Tujuh varian langka masuk dalam rekaman. Sesi ini menggunakan dialog mock dan eSpeak NG. Godot melaporkan 52 klip dialog selesai dan 26 pasien selesai. Rata-rata renderer mencapai 24,98 FPS, dengan lima frame terlambat dan nol kehilangan yang dilaporkan encoder.

Paket lokal `RS-Sehat-Kagak-Demo-26-Adegan.zip` memuat dua MP4 720×1280 pada 25 FPS dan pemutar `Daftar-Adegan.html`. Versi lengkap berisi 7.819 frame selama 312,76 detik. Versi aksi berisi 3.098 frame selama 123,92 detik dengan efek suara dinaikkan 12 dB. FFmpeg berhasil mendekode keduanya. Waktu dan judul 26 bab per video diperiksa dengan FFprobe. Pemutar lokal lulus uji pencarian, filter langka, perpindahan versi dan pengulangan di Chrome dengan ukuran layar desktop dan ponsel. Video dan arsip disimpan di luar Git.

### Pengukuran

Host Windows 6 vCPU, renderer Godot 4.8 Compatibility melalui ANGLE Microsoft Basic Render Driver. Render internal 360×640, target 25 FPS, HUD 720×1280 dan bayangan dinamis nonaktif. CPU dashboard memakai selisih penghitung waktu idle dan waktu total dari node:os untuk seluruh mesin. RAM host berasal dari totalmem dikurangi freemem. Nilai memori statis Godot berbeda dari working set proses.

| Sesi | FPS rata-rata | ms/frame | CPU host rata-rata | RAM host | Memori statis Godot |
|---|---:|---:|---:|---:|---:|
| [Sebelum revisi, 16 sampel tanpa encoder](docs/benchmarks/phase1-before.json) | 25,00 | 40,00 | 67,88% | 6,65 GiB | 71,19 MiB |
| [Uji antara Phase 2, 22 sampel tanpa encoder](docs/benchmarks/phase2-no-encoder.json) | 25,00 | 40,00 | 60,27% | 6,63 GiB | 76,45 MiB |
| [Demo 12 episode, FFmpeg ultrafast](docs/benchmarks/phase2-demo.json) | 24,94 | 40,11 | 75,23% | 6,71 GiB | 84,12 MiB |

Sampel dashboard demo diambil sekitar tiap 400 ms, sedangkan heartbeat diperbarui setiap detik. Rata-rata RSS Node 137,47 MiB. FPS terendah 20, CPU p95 92% dan maksimum 99%. Pada akhir sesi penghitung frame Godot yang terlambat menunjukkan 10, penghitung kehilangan encoder 0. Encoder menyelaraskan video ke jam audio dengan memakai ulang frame terakhir bila perlu. Ini tidak menjamin setiap frame keluaran unik. Data pembanding singkat dipengaruhi proses lain pada host.

Selama rekaman, 14 perubahan lokasi memerlukan rata-rata 17,51 ms, rentang 9,55–30,57 ms dari aktivasi set hingga frame_post_draw. Pengukuran mengecualikan startup dan tidak mencakup keterlambatan layar maupun streaming. Rentang antar-entri pasien berdasarkan sampel backend 10,38–13,25 detik. Ketiga visual dan paket berikutnya siap selama tindakan jika antrean masih mencukupi. Seluruh 24 klip melaporkan sinyal selesai. Data mentah meliputi durasi WAV, fase, konfirmasi visual, FPS, CPU, RAM dan waktu pergantian set.

### Regresi dan batas verifikasi

- `npm test` lulus 15/15. Pengujian mencakup migrasi konfigurasi, kompatibilitas cerita, bobot dan cooldown, pengulangan, penolakan ID lama, jeda pratinjau, perubahan prioritas, gift, pemulihan, keamanan admin, kontrak provider HTTP dan antrean 3.000 entri. `npm run build` lulus dengan peringatan direktif use client dari lucide-react.
- Godot grafis melalui ANGLE menghasilkan 18 pose dan 104 tangkapan aksi dari 26 varian. RS_VERIFY melaporkan 18 dan 26 sampel kelompok dengan nol kesalahan pada pemeriksaan masing-masing. Pemeriksaan mengukur panggul terhadap kursi, jarak pijak, tekukan lutut, grip telepon dan botol saat kontak, anchor kursi roda serta visibilitas satu set. Pemeriksaan visual sampel melengkapi uji koordinat. Belum ada pembuktian bebas clipping untuk setiap frame dan semua kemungkinan seed.
- Chrome headless pada 1360×990 serta 390×860 lulus uji navigasi sembilan halaman. Skenario menguji tiket, input pasien, pemindahan, gift, HARD, AI/TTS mock, pembandingan takes, pratinjau, replay, debug anchor, inspeksi lokasi, uji kamera, simpan dan reload. Sambungan renderer juga pulih setelah disconnect.
- [Uji 100 episode dipercepat](docs/benchmarks/phase2-soak.json) menggunakan Godot grafis dengan fallback subtitle. Dua promosi gift tidak mengganggu pasien aktif. Tidak ada pengulangan yang terdeteksi saat alternatif valid tersedia. Setelah 20 episode pemanasan, jumlah node stabil di 1.984. Rata-rata memori statis 12 sampel terakhir naik 0,146 MiB dari 12 sampel awal setelah pemanasan. Belum dilakukan soak 24 jam atau uji memori jangka panjang dengan Laras.
- Demo menggunakan enam lokasi. Galeri mencakup ketujuhnya. Setelah rekaman, lintasan scanner dipindahkan ke AnimationPlayer dan pemeriksaan ID serta dialog diperketat. Galeri, uji antrean dan build dijalankan kembali. Pencatatan performa menggunakan sesi rekaman tersebut.
- Provider AI eksternal, Laras jarak jauh, TikTok LIVE, gift uang nyata dan RTMP publik tidak diaktifkan. Pada beban tinggi, pertimbangkan profil ULTRA_LOW atau Laras di server kedua. Uji ulang beban nyata sebelum siaran.

## Phase 1 · Arsip awal

## 1 · Lingkungan

- Host Windows 6 vCPU, Microsoft Basic Display Adapter, 1024×768. Node 26.15.0, npm 11.21.3, FFmpeg 9.1, Godot 4.8 stable.
- Probe jendela native OpenGL gagal dengan pasangan Godot 4.8/Mesa 26.3.1 dan 4.5.1/25.2.8. DLL hanya di tools. Tidak ada perubahan DLL Windows.
- Probe grafis 8 frame lolos dengan gl_compatibility + opengl3_angle, Microsoft Basic Render Driver D3D11, window Windows. Ini baru uji inisialisasi.
- eSpeak NG WASM mengembalikan sampel Indonesia PCM 22050 Hz. Installer dan launcher dibuat. Linux belum diuji.

## 2 · Panggung dan kamera

- Jendela Godot Windows ANGLE dengan --showcase menghasilkan PNG 720×1280 untuk lima state termasuk dua close-up dan hasil. Diverifikasi pada gambar Wide, Doctor dan Patient. Legenda opsional dan visibilitas lawan bicara disesuaikan.
- Mesh bevel, material bersama, batching statis, avatar modular, animasi prosedural, pergantian kamera, potret dan HUD Nunito. Demo visual tahap ini memakai skrip lokal tanpa suara, belum menguji pipeline.

## 3 · Antrean dan protokol

- Node SQLite WAL, indeks antrean unik, transaksi pemesanan, sampling sebelum AI, fairness, ledger streak, peran dan WS dengan autentikasi. npm test 3/3, tsc bersih. Uji mencakup 3.000 entri, pemulihan PREPARING, hadiah ganda, perlindungan PLAYING, preset, moderasi.
- Koneksi WS dengan Godot, UI dan waktu episode belum diuji di tahap ini.

## 4 · Persiapan dan suara

- Uji awal gagal karena pemanggil belum mengirim teks ke worker. Diperbaiki, npm test 5/5. Tiga episode siap lalu pasien promosi disiapkan selama PLAYING. WAV Indonesia dan amplitudo diuji, perubahan difficulty mempertahankan episode aktif. Simulasi AI timeout dan TTS gagal lolos dengan subtitle.
- GDScript state machine dan signal finished lolos muat headless. Integrasi audio jendela dan layanan asli belum diperiksa. Tidak ada kunci Ollama atau suara Laras pribadi yang dipakai.

## 5 · Dashboard dan integrasi

- Build React/Vite dan TypeScript lulus. Browser Chrome Playwright melewati delapan halaman, login, jeda, tambah komentar, pencarian, pindah teratas, 30 koin, simpan HARD, uji dialog, preview WAV, lanjutkan, lebar 390 dan 1360. Tangkapan di data/integration.
- Sesi grafis ANGLE menerima episode melalui WS, berlanjut otomatis dengan tiga READY. Pada sesi pertama tipe int pada lerp mulut menyebabkan error. Diganti lerpf dengan float, dua episode berikutnya tanpa kesalahan skrip. Rekaman audiovisual dan efek khusus tahap berikutnya.

## 6 · Animasi tindakan

- Registry Godot berisi 12 adegan dan properti reusable. Uji jendela --showcase --gallery menghasilkan 12 PNG. Tinjauan visual menemukan sandaran kursi di depan ranjang dan bentuk hati kurang jelas. Sandaran kini disembunyikan saat kamera ranjang dan hati memakai dua mesh berlekuk. Tidak ada action kosong kecuali NONE yang disengaja untuk jalur aman atau whitelist kosong.
- Peran virtual menggunakan seed, potret atau nama saat event. CHAOS dan SPECIALIST menambah reaksi pada adegan. Uji visual foto CDN dan event live belum dilakukan.

## 7 · TikTok dan FFmpeg

- tiktok-live-connector 2.6.0 dimuat lokal, CHAT/GIFT/ERROR dan method on tersedia. Adapter terpisah, tidak menyambung saat boot. Belum ada uji dengan akun TikTok. Gift live terkunci.
- ffmpeg 9.1 menolak opsi input thread_queue_size. Diperbaiki. Tes skrip juga sempat salah memanggil Response.ok sebagai fungsi, lalu dikoreksi.
- Rekaman Windows data/integration-film-DKpO02 lolos. FFprobe 720×1280 H.264 748 frame (29,920 dtk), AAC 29,907 dtk. Volumedetect rata-rata −22,0 dB dan puncak −2,2 dB. Filmstrip memuat dua giliran lengkap, pergantian kamera, dua tindakan dan peralihan ke pasien ketiga. Tidak ada RTMP keluar.
- Galeri semua tindakan diuji ulang, hasil di data/contact.png.

## 8 · Profiling, stabilitas dan rilis lokal

Pengujian Windows dilakukan pada 13 Desember 2026 dengan jendela Godot Compatibility, driver opengl3_angle, Microsoft Basic Render Driver, tanpa GPU khusus. Rekaman diambil dari gambar viewport dan mixer internal dengan driver audio Dummy. CPU dan RAM berikut merupakan seluruh host. FPS dihitung dari laporan renderer, termasuk saat awal atau pergantian profil. Pengukuran singkat ini tidak membuktikan kesiapan 24/7.

| Uji rekaman x264 | Sampel 1 dtk | FPS rata-rata | ms/frame | CPU host | RAM terpakai | Frame terlewat* |
|---|---:|---:|---:|---:|---:|---:|
| [LOW awal](docs/benchmarks/baseline.json) | 30 | 19,23 | 51,01 | 79,37% | 6,64 GiB | 24 |
| [LOW setelah worker JPEG](docs/benchmarks/low-25.json) | 32 | 24,44 | 40,11 | 91,44% | 6,78 GiB | 0 |
| [ULTRA_LOW 15 FPS](docs/benchmarks/ultra-low-15.json) | 28 | 15,32 | 66,25 | 58,18% | 6,58 GiB | 0 |

*Selisih penghitung frame dengan delta melebihi 1,5 interval target. Encoder dapat menggandakan frame terakhir sesuai clock audio. Nilai nol tidak menjamin bahwa setiap frame hasil encoding unik. Sampel awal LOW setelah optimasi pernah melaporkan 7 FPS. Pada perpindahan ke ULTRA_LOW, sampel awal masih membaca FPS profil sebelumnya. CPU puncak masing-masing uji mencapai 98%, 100%, dan 93%.

- Default LOW 360×640 dan 25 FPS dipertahankan. Mulai uji panjang dengan ULTRA_LOW dan **FPS encoder 15** untuk ruang CPU tambahan. Uji kembali bila memakai Laras pada host yang sama.
- Rekaman LOW 32 detik menghasilkan H.264 720×1280 dan AAC dengan durasi 31,960 dan 31,951 detik. Dua episode selesai pada 13,700 dan 11,734 detik di SQLite. Klip data/demo.mp4 memuat dua episode dan dipangkas menjadi 25,04 detik, 626 frame. Sampel audio diverifikasi dengan mendengarkan komentar dan jawaban mock berbahasa Indonesia.
- Pengemasan JPEG dipindahkan dari game loop ke worker tunggal. Worker eSpeak digunakan ulang. Pembersihan cache melindungi audio dalam persiapan. Secret dashboard dienkripsi dengan scrypt dan AES-GCM. Audit npm menemukan masalah sharp, diperbarui ke 0.35.6, kemudian audit melaporkan 0 kerentanan.
- Installer Windows via PowerShell 7 dan CMD berhasil memasang ulang 96 dependensi dan membangun TypeScript/Vite. Windows PowerShell 5 lokal berstatus Restricted. Launcher CMD memakai Node langsung tanpa mengubah kebijakan sistem. DLL Mesa percobaan sudah dibuang dari tools. start-dev.ps1 -Demo, Hentikan.cmd dan stop-dev.ps1 diuji.
- npm test lulus 10/10 termasuk kontrak HTTP lokal, autentikasi HTTP/WS, 3.000 antrean, backup, recovery, idempotensi done, penolakan JSON berbahaya, peran dan prefetch. Build berhasil dengan peringatan nonfatal Vite mengenai directive use client di lucide-react. Dashboard diuji ulang melalui tiket login sekali pakai, pembanding takes 1/2/3 dan putus sambung renderer. Kode browser otomatis berada di scripts/browser-check.ts.
- [Pratinjau dashboard](docs/preview/dashboard.png), [layar ponsel](docs/preview/mobile.png), [kamera utama](docs/preview/kamera-lebar.png) dan [galeri 12 adegan](docs/preview/tindakan.png) dihasilkan dari sesi lokal.

- Uji tambahan --eco --faults dengan jendela grafis dan rekaman selama 33 detik lulus. AI timeout dan TTS failure aktif bersamaan. Pasien pertama tetap selesai saat menerima jabatan direktur, pasien 6 mendapat VIP dan tampil sebelum pasien 2. Dua episode selesai, pasien ketiga mulai, tidak ada error GDScript. [Frame VIP aktual](docs/preview/gift-vip.png) dan [sampel urutan](docs/benchmarks/urutan-gift.json) tersedia. Kolom sampel berturut-turut adalah fase, FPS, jumlah READY, encoder, jumlah selesai dan nomor aktif.

### Batas verifikasi

- Ollama Cloud, OpenAI-compatible dan Laras baru diuji melalui server kontrak lokal dengan payload dan WAV uji. Kualitas dan latency layanan asli belum diukur. Dialog mock dan eSpeak NG masih digunakan untuk demo.
- Tidak ada login TikTok, aktivasi gift live, pengiriman RTMP/RTMPS, akses suara pribadi atau uji jaringan publik. Integrasi connector diuji dengan fixture protobuf dan impor library. Validitas kebijakan dan ketersediaan API platform perlu diperiksa untuk akun operator.
- Skrip Linux lolos bash -n. Belum ada uji runtime Xvfb, LLVMpipe Linux, PulseAudio, systemd, rotasi log atau soak test 24 jam. Capture RDP saat disconnect belum diuji.
- Moderasi berbasis aturan dan validasi keluaran memiliki keterbatasan bahasa. Simulasi tidak cocok sebagai layanan kesehatan atau penilai kondisi klinis.
