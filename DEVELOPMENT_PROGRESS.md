# Catatan implementasi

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
