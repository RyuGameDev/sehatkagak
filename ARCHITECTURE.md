# Arsitektur RS. Sehat Kagak

## Batas tanggung jawab

| Modul | Fungsi |
|---|---|
| backend/src/main.ts | Bind loopback, direktori data, proses Godot, sinyal dan pemeliharaan |
| backend/src/api | HTTP admin, status, foto, penyimpanan rahasia dan perintah operator |
| backend/src/database, queue, events | SQLite WAL, transaksi antrean, sampling, fairness dan ledger gift |
| backend/src/episodes, ai, tts | Penjadwalan, provider, validasi, audio dan prefetch |
| backend/src/connectors | Pembaca TikTok opt-in dan proses FFmpeg |
| backend/src/websocket | Satu renderer terautentikasi dan subscriber admin |
| game/scripts | Mesh bersama, SubViewport, mesin state, audio, heartbeat dan capture |
| game/characters, scenes, animations, ui | Avatar, ruang, kamera, properti tindakan dan overlay |
| shared/catalog.ts, config/settings.ts | Katalog tindakan, preset, contoh, default dan validasi Zod |
| dashboard/src | Aplikasi React yang dikompilasi Vite dan disajikan backend yang sama |

Satu proses Node memiliki satu database. Godot dan Node berbagi direktori audio di host yang sama. AI dan Laras dapat berada di host lain. Tidak ada RPC ke layanan luar dalam render loop.

## Aliran episode

1. Masukan dari formulir simulasi atau adapter chat melalui pemeriksaan identitas, spam, panjang dan risiko. Teks yang diterima dipertahankan persis. ID platform di-hash. Seed avatar diturunkan dari ID, terpisah dari foto profil.
2. INSERT berlangsung dalam BEGIN IMMEDIATE. Indeks unik parsial membatasi satu antrean aktif per user dan satu baris PLAYING global. Perubahan posisi, pemberian efek dan penulisan ledger terjadi dalam transaksi sinkron tanpa menunggu jaringan. Posisi tersimpan adalah urutan dasar. Dashboard menerima urutan efektif setelah fairness.
3. Poll 150 ms memeriksa perubahan versi dan menjalankan pipeline hanya bila diperlukan. Default tiga entri teratas dipersiapkan, dengan dua slot AI dan satu TTS. Antrean pekerjaan diberi peringkat ulang saat urutan berubah. Pekerjaan yang sedang berjalan diteruskan. Pekerjaan promosi dapat memakai satu slot orkestrasi tambahan, tetap dalam batas konkurensi provider.
4. Outcome dikunci ketika WAITING menjadi PREPARING. Hasil sampling disimpan sebelum request AI. Persiapan suara komentar asli dan respons dokter berjalan bersamaan. Setelah memilih pasangan aksi dan varian, pipeline mengirim daftar yang cocok dan pasangan yang dipesan ke AI. Untuk cerita tertentu, validator mencocokkan action, variant dan kata kunci dialog dengan reservasi sebelum TTS. Jika terdeteksi risiko serius, episode melewati AI dan undian. Hanya respons bantuan profesional yang digunakan.
5. Audio dokter baru disintesis setelah respons tervalidasi. Clip berisi hash, durasi dan deret amplitudo 25 Hz. WAV mono PCM16 diperiksa, dinormalisasi dan dipindahkan atomik dari berkas sementara. Nama berkas hanya berasal dari SHA-256 atas versi skema, teks, ID, path dan versi suara, takes serta provider. Cache memiliki TTL dan batas ukuran. Pembersihan mempertahankan WAV untuk pekerjaan aktif, bundle siap, pemutaran, dan idle.
6. Episode lengkap menjadi READY. Kebijakan subtitle adalah bundle valid dengan satu atau dua clip null, sedangkan skip menandai FAILED. Godot menerima daftar preload terpisah dan membalas prepared per visualId. Studio menunggu konfirmasi entri pertama sebelum PLAYING. Dashboard menampilkan penyebabnya. Tidak ada pemutaran diam-diam di backend saat game offline.
7. Hanya backend boleh memilih pasien untuk PLAYING. Godot menampilkan satu pasien dalam instance yang dipakai ulang. State berjalan melalui IDLE, WAITING_FOR_READY_EPISODE, PATIENT_ENTER, PATIENT_TALKING, DOCTOR_TALKING, TREATMENT, RESULT, PATIENT_EXIT, NEXT_PATIENT. Signal AudioStreamPlayer.finished mengakhiri dialog. Batas waktu hanya melindungi dari berkas hilang, subtitle tanpa suara atau playback macet.
8. Konfirmasi done harus cocok dengan episodeId aktif. Konfirmasi ulang tidak mengubah hitungan. Kehilangan koneksi mengembalikan PLAYING menjadi READY sehingga pemutaran bisa diulang dari awal. Restart juga mengembalikan PREPARING ke WAITING dengan outcome lama. Ini memberi jaminan satu penyelesaian, tetapi pemutaran bisa diulang setelah interupsi.

## Perubahan dan kegagalan

- Perubahan urutan mempertahankan audio yang cocok. Jika gift mengganti aksi pasien yang menunggu, pipeline membatalkan persiapan lama dan menyusun paket yang konsisten dengan hasil yang telah dikunci. Jika aksi tidak cocok, prioritas antrean tetap berlaku. PLAYING selalu dipertahankan. Pratinjau terpisah dari statistik pasien.
- Penggantian model, prompt, karakter, intensitas, panjang dialog, aksi aktif, kunci provider, profil, versi, takes atau kebijakan suara membatalkan persiapan dan bundle yang belum dimainkan. Perubahan distribusi juga menghapus hasil sampling untuk antrean belum dimainkan. PLAYING tetap selesai dengan dialog dan media semula. Performa dan mixer dapat berubah saat berjalan. Parameter encoder berlaku pada sesi selanjutnya.
- Saat AI gagal, sistem memilih dialog lokal sesuai pola keluhan dan hasil. Saat TTS gagal tersedia subtitle, mock atau skip. Permintaan sementara mencoba maksimal tiga kali dengan penundaan 250 dan 500 ms. Setelah tiga kegagalan, circuit breaker masing-masing menahan panggilan 30 detik. Simulator gangguan menghasilkan kegagalan terkontrol agar fallback bisa diuji cepat.
- Idle hanya memakai WAV yang sudah disiapkan saat antrean berisi pasien. Tidak ada polling provider saat kosong. Heartbeat hilang lebih dari 10 detik atau lease pemutaran di atas 120 detik menutup sesi renderer. Proses Godot yang keluar dengan kode gagal dicoba ulang dengan backoff terbatas.

## Protokol dan akses

Dashboard dilayani dari origin backend. GET /health hanya menampilkan keberadaan layanan dan renderer. API privat menggunakan header Authorization Bearer. POST /api/control memuat op dan parameter tervalidasi. GET /api/status, /api/config, /api/queue, /api/logs, /api/gifts, /api/frame serta /api/audio/{hash} menyediakan data. Hanya hash WAV yang diterima pada rute berkas. Setiap respons memakai no-store, CSP dan nosniff. Server membatasi laju, ukuran payload serta jumlah koneksi.

WS /ws mengharuskan pesan pertama berisi role dan token dalam 3,5 detik. Token renderer acak berbeda tiap proses dan dikirim lewat environment proses game. Admin hanya menerima status lewat WS dan melakukan perubahan lewat HTTP. Pesan server untuk game mencakup config, roles, stats, preload, episode, rehearse, previewStop, gift, capture dan stop. Balasan game berisi prepared, phase, heartbeat, previewDone dan done. Audio capture diawali byte 65 lalu PCM stereo f32le. Gambar berupa JPEG. Godot mengompresi frame di worker dengan maksimal satu tugas aktif. Preview admin ringan sekitar 1,5 gambar per detik. FFmpeg mengikuti clock PCM, menggandakan frame terakhir bila perlu dan memiliki batas buffer.

### Rahasia dan privasi

- Token admin acak dibuat pada data/admin.token bila ADMIN_TOKEN kosong. Tiket login sekali pakai pada data/buka-dashboard.html berlaku selama 10 menit. Tiket ditukar dengan token melalui HTTP lokal lalu dihapus dari fragment. Browser menyimpan token dalam sessionStorage sampai keluar atau tab ditutup.
- Kredensial yang dimasukkan lewat dashboard disimpan dalam data/local.secrets menggunakan AES-256-GCM dan kunci hasil scrypt atas token admin. Konfigurasi mengembalikan flag keberadaan. Simpan token di luar direktori data melalui environment produksi. Akses baca ke token dan file terenkripsi bersamaan memungkinkan dekripsi. Simpan .env, token dan backup dalam akun OS privat. Rotasi token memerlukan pengarsipan local.secrets dan pengisian ulang kunci.
- Provider hanya menggunakan origin terdaftar dan tidak mengikuti redirect. Foto TikTok dibatasi ke domain CDN, HTTPS, DNS IPv4 terpilih, ukuran 512 KiB dan empat juta piksel, lalu dikonversi menjadi JPEG 128×128. Jika gagal, identitas pasien tetap tampil sebagai inisial.
- Log tidak mencatat prompt, isi respons, URL stream lengkap, referensi suara atau nilai token. Data identitas pasien terminal dianonimkan setelah tujuh hari, ledger kedaluwarsa dalam tujuh hari. Hapus riwayat memerlukan konfirmasi, mengosongkan statistik, peran, ledger dan log serta membersihkan WAV bebas. Rekaman dan backup lama perlu dikelola terpisah.

## Menambah tindakan

Daftarkan tindakan di shared/catalog.ts, cerita di game/assets/stories.json, dan batas kompatibilitas pada config/settings.ts. Lengkapi properti di game/animations/props.gd serta callback di game/animations/actions.gd. Callback menerima waktu ternormalisasi. stop membatalkan tween dan merapikan properti. Penempatan berikutnya memulihkan pose. CameraDirector mempertahankan transform sampai shot baru dipilih. Lihat [panduan sinematik](docs/CINEMATIC.md). Jalankan npm test dan uji jendela grafis dengan argumen pengguna `-- --showcase --gallery`, mengatur RS_DATA ke direktori absolut yang ada. Selalu periksa tangkapan hasil dan game.log setelah mengubah framing atau properti.
