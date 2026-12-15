# RS. SEHAT KAGAK

[Demo lengkap 25 episode](docs/DIRECTION.md#demo-lengkap-25-episode) · [Studio dan galeri fase 4](docs/DIRECTION.md) · [Ekspresi dan kejutan suster](docs/preview/phase4/ekspresi.jpg) · [Panduan akting dan rekaman fase 3](docs/ACTING.md) · [Galeri fase 3](docs/preview/phase3/adegan.jpg) · [Hasil pengujian](DEVELOPMENT_PROGRESS.md)

Simulator komedi 3D berformat 9:16. Penonton menulis satu keluhan. Backend menyiapkan respons dokter dan suara di muka, lalu Godot mengatur kamera, ekspresi, hasil dan tindakan secara otomatis. Seluruh hasil bersifat fiktif. Aplikasi ini bukan layanan kesehatan.

## Mulai di Windows

1. Klik dua kali **Mulai.cmd**. Pada instalasi pertama diperlukan internet untuk paket portabel, npm dan build. Windows x64 modern harus menyediakan curl, tar dan certutil. Proyek ini juga mendukung Node yang sudah terpasang mulai 24.12.
2. Biarkan terminal dan jendela Godot terbuka. Dashboard di [127.0.0.1:3210](http://127.0.0.1:3210) dibuka menggunakan tiket lokal. Jika perlu, buka `data/buka-dashboard.html` satu kali dalam 10 menit sejak startup, atau masukkan nilai dari `data/admin.token`. Bila ADMIN_TOKEN ditentukan di .env, gunakan token itu.
3. Pada **Ringkasan**, periksa status Godot dan tampilan kamera. Klik **Tambah pasien**, masukkan username dan komentar, lalu **Masuk antrean**. Demo memasukkan delapan pasien jika antrean kosong. Setiap pasien otomatis diganti seusai episode. Tidak ada koneksi TikTok atau siaran publik otomatis.
4. Pilih **Rekam lokal** dan **Hentikan output** untuk menyimpan MP4 di `data/`. Tunggu log selesai sebelum menutup server. Tutup dengan **Hentikan.cmd** atau Ctrl+C pada terminal. Menutup jendela Godot saja meninggalkan server aktif.

## Studio sinematik

Profil LOW, BALANCED dan HIGH menargetkan 30 fps untuk game dan video. Buka **Pratinjau game** untuk melihat gerakan langsung. [Contoh adegan](docs/preview/phase4/aksi-30fps.jpg) menampilkan serah terima obat, ranjang, ambulans, hujan, telepon dan kipas VIP. [Panduan pemutaran](docs/DIRECTION.md#gerak-dan-rekaman) menjelaskan pengaturan, dialog tambahan dan cara menguji.

Lihat [pengaturan dan perbandingan fase 4](docs/DIRECTION.md) untuk mengatur warna ruang periksa, antrean, pilihan kamera, batas komentar, tempo cerita dan musik. Tab **Suara** menyediakan dua trek orisinal dan satu slot impor. Untuk mencoba alur percakapan panjang, pilih tempo **Hiburan** di **Dialog**, simpan lalu tambahkan komentar contoh di **Antrean pasien**.

Buka **Studio sinematik** untuk memilih salah satu dari 18 avatar, 13 tindakan dan 25 varian cerita. Di **Pratinjau adegan**, coba [Tablet raksasa, Suntikan jumbo dan scan dompet](docs/DIRECTION.md#dua-kejutan-suster-dan-scan-dompet). **Putar adegan** mengikuti lokasi yang terikat pada cerita. **Lihat lokasi** memeriksa set yang dipilih. **Uji duduk** dan **Uji kamera** dimulai di ruang pemeriksaan. Centang **Tampilkan anchor saat uji** untuk melihat penanda rig dan properti. Pengaturan debug dalam tab Karakter juga memengaruhi tampilan utama.

Pratinjau tersedia pada simulasi saat perekaman berhenti. Studio menyimpan perubahan pengaturan sebelum uji, menjeda gambar dan suara episode aktif, lalu melanjutkan episode tersebut saat selesai. Gunakan **Akhiri uji** untuk kembali lebih awal.

Lihat [perbandingan gambar](docs/preview/phase2/comparison.png), [galeri kamera](docs/preview/phase2/cameras.png), [galeri tindakan](docs/preview/phase2/stories.png) dan [panduan teknis](docs/CINEMATIC.md). [Demo MP4 lokal](data/phase2-demo.mp4) disimpan terpisah dari Git dan ZIP sumber.

### PowerShell 7

Jalankan dari direktori yang memuat package.json. Windows PowerShell 5 yang membatasi skrip lokal dapat menggunakan file CMD di atas.

```powershell
.\setup-windows.ps1
.\start-dev.ps1 -Demo -Dashboard
```

Gunakan terminal kedua untuk benchmark atau berhenti.

```powershell
.\scripts\benchmark.ps1 -Seconds 60
.\stop-dev.ps1
```

- `-Demo` mengisi antrean bila kosong. Startup biasa hanya mengisi demo pada database baru. `-NoDemo` meniadakan pengisian awal. `-NoGame` menjalankan server dan dashboard saja. `-Build` membangun ulang dashboard. `-Dashboard` membuka browser lokal.
- `npm run build` menjalankan pemeriksaan TypeScript dan Vite. `npm run dev` membuka game bersama backend. `npm start` hanya menjalankan backend yang juga menyajikan dashboard yang telah dibangun.
- Untuk uji tanpa speaker, setel `RS_MUTE=1`. Rekaman internal tetap mendapatkan audio. Gunakan `RS_DATA` dan `PORT` untuk database dan port uji terpisah. Jangan jalankan dua backend terhadap direktori data yang sama.
- Petunjuk Linux tersedia di [deployment](docs/DEPLOYMENT.md). Detail profil, angka benchmark, keterbatasan dan bukti tiap fase ada di [catatan pengembangan](DEVELOPMENT_PROGRESS.md).

## Coba simulasi

**Antrean pasien** mendukung pencarian, tambah manual, pasien acak, batch 10/100/1.000, pindah, lewati, hapus dan kosongkan dengan konfirmasi. Jeda menahan pemilihan berikutnya dan membiarkan pasien aktif selesai. Default 150 karakter. Komentar terlalu panjang, tautan, deretan nomor, bahasa kasar tertentu atau pola manipulasi prompt dapat ditolak. Satu ID hanya punya satu entri aktif. Cooldown awal 30 detik.

**Gift & event** menyediakan editor tier dan simulator koin serta streak untuk pasien simulasi. Pilih pasien yang sedang menunggu untuk melihat efek posisi. Tier tertinggi yang sesuai dipakai secara default. Satu hingga sembilan koin menaikkan posisi sesuai jumlah koin. Tier berikutnya mulai pada 10, 30, 50, 100, 200, 500 dan 1.000 koin. Default membatasi dua giliran prioritas berturut-turut ketika ada pasien gratis. BOOST mengalikan kenaikan dengan koin. Nilai 1.000.000 pada tier lain berarti maju hingga depan. Jabatan dokter dan direktur mengikuti durasi aturan dalam detik. Event pada pasien aktif tidak memotong dialog. Semua hadiah hanya memengaruhi hiburan virtual.

**Pengaturan game** mengatur EASY, NORMAL, HARD dan CUSTOM. Total manual wajib 100%. Hasil diundi sekali sebelum pembuatan dialog. Keluhan berisiko yang dikenali menggunakan pesan pertolongan profesional tanpa diagnosis, tindakan komedi atau stempel. Filter lokal berupa heuristik, sehingga operator tetap perlu memoderasi konten sebelum digunakan untuk publik.

**Laboratorium simulasi** ada di Ringkasan dan Antrean pasien. Tindakan membuat pasien contoh di depan antrean. Untuk menguji fallback, nyalakan Timeout AI atau Gagal TTS dan tambah pasien baru. Episode READY tidak dibuat ulang hanya karena simulasi gangguan. Putus renderer menutup koneksi WS sehingga Godot menyambung kembali. Restart worker mengulang pekerjaan persiapan, sedangkan uji restart penuh dilakukan dengan menghentikan dan memulai ulang studio menggunakan direktori data yang sama.

## Provider

Salin .env.example menjadi .env bila diperlukan. Layanan membaca .env saat startup. Konfigurasi model awal diambil dari lingkungan saat SQLite baru dibuat, kemudian pengaturan dashboard tersimpan di SQLite. Kunci yang disimpan lewat dashboard diutamakan dari local.secrets. URL baru memerlukan pengisian ulang kunci. Perubahan daftar origin, token admin, direktori atau port memerlukan restart.

### AI dokter

Setiap giliran memakai satu sudut dan satu balon. Di **Studio sinematik → Dialog**, atur batas untuk dokter dan pasien secara terpisah. Nilai awal dokter adalah 18 kata, 130 karakter dan 4 baris. Backend memeriksa ukuran balon sebelum sintesis. Jika jawaban terlalu panjang, model mendapat satu kesempatan untuk meringkasnya. Jika masih gagal, game memakai tanggapan lokal yang singkat.

Ollama memilih adegan dari konteks keluhan dan menulis jawaban dr. Bimo serta diagnosis komedi dalam satu respons. Di **Provider AI → Uji provider**, pilih **Status untuk tes**, masukkan “Dok, tiap Senin saldo saya habis buat bayar kos” dan klik **Jalankan tes**. Periksa nama provider, adegan, ucapan dan **Diagnosis di kartu**. Jika model menangkap masalah uang, adegan yang sesuai adalah scan dompet. Saat tidak ada yang cocok, model dapat memilih [adegan umum](docs/DIRECTION.md#pemilihan-adegan-oleh-ollama). Status uji tidak memengaruhi antrean.

Pada panggilan direktur, dokter mengangkat gagang, menjawab direktur, lalu menutup telepon sebelum menanggapi pasien. Stempel hasil mendahului aksi visual. [Cara menguji tujuh episode dan memeriksa kunci kamera](docs/DIRECTION.md#menjalankan-ulang-pemeriksaan).

Ollama Cloud menjadi pilihan awal. Tanpa API key, endpoint resmi menggunakan MockAIProvider secara otomatis. Mock memakai lelucon berbasis pola dan hasil yang dipilih server. Tidak ada pengunduhan GPT-OSS.

| Jalur | Base URL | Model |
|---|---|---|
| Ollama Cloud | https://ollama.com | gpt-oss:120b |
| Gateway lokal terautentikasi ke cloud | http://127.0.0.1:11434 | gpt-oss:120b-cloud |
| OpenAI-compatible | origin operator dengan path API, misalnya /v1 | sesuai server |

Pada Provider AI isi URL, model, kunci dan prompt, lalu jalankan tes. Endpoint tambahan harus ada di AI_ORIGINS, dipisahkan koma. Gunakan effort off jika model tidak menerima parameter reasoning. Ollama memakai POST /api/chat dengan stream false, think low dan bearer bila tersedia. JSON diperiksa dengan Zod. Konten reasoning tidak dikirim ke audio. Hanya teks keluhan yang dikirim ke AI, tanpa ID, nama atau foto.

Implementasi mengikuti [model GPT-OSS cloud](https://ollama.com/library/gpt-oss:120b-cloud), [batasan keluaran terstruktur](https://docs.ollama.com/cloud), [chat](https://docs.ollama.com/api/chat) dan [pengaturan thinking](https://docs.ollama.com/capabilities/thinking).

### Suara

Simulasi menggunakan eSpeak NG bahasa Indonesia secara lokal lewat WASM. Suara ini terdengar sintetis dan ditandai **MockTTS**. Label **MockAI** menandai respons simulasi atau respons lokal cadangan. Laras dijalankan terpisah sesuai [repositori resmi Laras TTS](https://github.com/Urdemonlord/laras-tts). Tidak ada referensi suara pribadi dalam proyek.

1. Siapkan rekaman bersih dengan izin pemilik, sekitar 10–15 detik bertempo natural, di mesin Laras.
2. Di Suara & TTS pilih laras, isi URL, token serta path absolut WAV server untuk doctor_male, doctor_female, patient_male, patient_female dan nurse. Path kosong menggunakan default server. Naikkan versi saat isi rekaman berubah. Profil nurse tersedia untuk tes dan pengembangan. Dialog episode hanya berasal dari pasien dan dokter.
3. Default Laras adalah http://127.0.0.1:8080. Agar memakai mesin lain, gunakan jaringan privat, autentikasi, firewall, dan sebaiknya TLS atau tunnel. Masukkan origin ke TTS_ORIGINS sebelum restart. Jangan mengekspos Laras ke internet.
4. Simpan dan periksa GET /health lalu POST /tts. **Bandingkan takes 1–3** menggunakan teks dan profil yang sama. Tes menampilkan durasi, latency dan penanda cache. Mock mengabaikan perbedaan kualitas takes. Default satu take dan satu sintesis paralel. Mode gagal dapat menggunakan subtitle, mock, atau mengakhiri entri sebagai FAILED.

### TikTok dan encoder

Adapter [TikTok-Live-Connector](https://github.com/zerodytrash/TikTok-Live-Connector) versi 2.6.0 bersifat komunitas dan hanya menerima event. Masukkan akun di Ringkasan lalu konfirmasi Hubungkan untuk memulai pembaca. Ketersediaan upstream, perubahan protokol, penandatanganan serta pembatasan wilayah bisa memengaruhi koneksi. Mode simulasi tetap tersedia.

**Gift live bawaan terkunci.** Operator harus memeriksa kebijakan terbaru dan hak akses akun sebelum mengubah LIVE_GIFTS_REVIEWED menjadi 1, restart dan mengaktifkan opsi gift live di dashboard. Pemeriksaan kebijakan tidak diotomatisasi. Jangan mengaitkan gift dengan imbalan nyata atau janji kesehatan.

Untuk siaran, atur host yang diizinkan dan kunci di Performa. Ikuti [uji lokal dan prosedur siaran](docs/DEPLOYMENT.md). Sambungan chat, perekaman dan siaran merupakan kontrol terpisah.

## Verifikasi

```powershell
npm.cmd test
npm.cmd run build
npm.cmd run record-test -- 32
npm.cmd run record-test -- 28 --eco
npm.cmd run record-test -- 33 --eco --faults
```

Tes kontrak memakai HTTP loopback dan tidak memerlukan akun. Tes rekaman menjalankan jendela Godot nyata di port 3239, menyimpan database uji, riwayat state, benchmark dan MP4 terisolasi di data/integration-film-*. Untuk pengujian antarmuka jalankan `start-dev.ps1 -Demo` dengan RS_DATA=data/integration-browser dan PORT=3238, lalu jalankan `node scripts/browser-check.ts` di terminal lain dengan variabel yang sama. Setel CHROME_BIN bila Chrome berada di lokasi lain. Gunakan direktori uji baru karena tes mengubah antrean dan difficulty.

Baca [arsitektur](ARCHITECTURE.md), [panduan operasional](docs/DEPLOYMENT.md) dan [lisensi komponen](docs/LICENSES.md).
