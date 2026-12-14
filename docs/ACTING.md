# Menyutradarai dr. Bimo

Di Studio, mulai dari keluhan singkat seperti *Dok, saldo saya tinggal lima ribu.* Bimo mencatat saat pasien bicara, berhenti menulis dan mengangkat alis. Balasan dokter memberi konteks untuk aksi. Pasien hanya menanggapi dengan gerakan dan ekspresi. Untuk melihat hasil tanpa mengubah antrean, gunakan uji akting saat pemutaran berhenti. Akhiri uji sebelum memutar antrean.

## Akting dan suara

- [Katalog bersama](../game/assets/acting.json) memuat 26 gestur, 14 ekspresi dan 10 perilaku latar. Backend dan Godot membaca ID yang sama. [Pengatur gerak](../game/characters/acting_controller.gd) memadukan langkah, badan, arah kepala, alis, mata dan tangan. Sasaran kontak tangan mendapat prioritas saat memegang benda. [Arahan dialog](../game/animations/dialogue.gd) menggerakkan berkas, pulpen, botol, kacamata dan gagang telepon bersama karakter.
- [Rencana akting](../backend/src/episodes/acting.ts) menentukan kapan Bimo mendengar dan membalas, serta kapan kamera beralih ke pasien. Kolom `gestures[].at` dari AI berada dalam rentang 0 hingga 1. Backend menghitung detik sesuai durasi suara, menyortir gestur dan memberi waktu jeda. Instruksi tak dikenal atau di luar batas memakai rencana lokal. Respons lama tanpa kolom animasi tetap dapat dimainkan. Pilihan akhir episode tetap di backend.
- Tujuh gaya Bimo mengatur pilihan kata, gestur, intensitas, waktu reaksi, ekspresi dan pilihan suara otomatis. Pilihan lama dipetakan saat dibaca. Prompt bawaan diperbarui bila masih identik dengan teks lama. Prompt kustom tetap milik operator. Gaya berlaku per episode tanpa menyimpan suasana hati lintas shift.
- [Ruang tunggu](../game/scenes/waiting.gd) menggunakan kembali tiga model pasien dan satu suster. Perubahan antrean menunggu momen aman untuk mengganti pemeran. Avatar pasien aktif dan antrean menggunakan seed yang sama. Kamera dekat mengurangi frekuensi gerak latar dan aktor di luar bidang pandang bisa dilewati.
- [Efek audio](../game/scripts/sound.gd) dibuat secara prosedural. Penanda waktu mengikat langkah, bunyi alat, pintu, hujan, roda dan efek komedi ke aksi. DoctorVoice, PatientVoice, SFX, Ambience dan Music memakai bus terpisah yang masuk ke Master. Ducking meredam suasana dan musik selama dialog.
- Untuk Laras, gunakan satu rekaman bersih berizin per suara di server Laras. Pilih dokter, referensi ekspresif opsional, pasien laki-laki dan perempuan serta suster bila dibutuhkan. Naikkan versi referensi saat mengganti isi rekaman di jalur yang sama. Mode otomatis dapat memakai referensi ekspresif pada gaya sarkastik atau kacau. Cek sambungan dan dengarkan beberapa keluhan pendek maupun panjang sebelum siaran. Pengucapan, intonasi dan latensi layanan asli masih perlu diukur.

## Reproduksi uji di Windows

Gunakan Node 24.12 atau lebih baru, dependensi proyek, Godot 4.8, FFmpeg, FFprobe dan PowerShell 7. Jalankan dari root repositori. Atur `RS_PWSH` ke lokasi pwsh.exe bila belum masuk PATH. Siapkan port lokal 3276 dan gunakan direktori data terpisah.

```powershell
npm.cmd test
npm.cmd run build
node scripts/cinematic-demo.ts --acting
```

Perintah terakhir merekam 26 episode dengan data uji, AI dan TTS mock. [Daftar pasien](../scripts/phase3-cast.ts) dan [pencatat demo](../scripts/phase3-track.ts) mengunci urutan varian yang kompatibel khusus proses rekaman. Frekuensi akhir langka dalam demo disengaja. Dalam siaran normal, pemilih berbobot, kompatibilitas hasil, jeda dan pencegahan pengulangan tetap berlaku.

Gunakan nama folder hasil rekaman yang dicetak di terminal untuk mengganti `integration-cinema-XXXXXX` berikut.

```powershell
node scripts/phase3-report.ts data/integration-cinema-XXXXXX data/phase3
```

Laporan memuat waktu audio dan indeks frame awal episode pada 25 fps. FFmpeg membuat dua MP4 berbab dari rekaman yang sama. Versi pendek selesai sesudah pasien ke-17. Versi lengkap meliputi semua pasien. Opsi `RS_PROFILE=1` mencetak data tiap frame selama pengujian. Biarkan nonaktif dalam siaran.

Untuk menguji pose dan kontak tanpa memutar antrean, jalankan Godot dengan opsi berikut. Galeri membutuhkan keluaran grafis untuk menghasilkan gambar.

```powershell
$env:RS_DATA = Join-Path $PWD 'data/galeri'
New-Item -ItemType Directory -Force -Path $env:RS_DATA | Out-Null
$godot = '.\tools\Godot_v4.8-stable_win64_console.exe'
& $godot --path game --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --showcase --gallery --acting-test
& $godot --path game --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --showcase --gallery
& $godot --path game --rendering-method gl_compatibility --rendering-driver opengl3_angle -- --showcase --gallery --seats
```

## Cara membaca hasil

[Profil rekaman](benchmarks/phase3.json) memisahkan waktu frame Godot, statistik perekam, durasi episode, pergantian lokasi dan proses Windows. [Catatan implementasi](../DEVELOPMENT_PROGRESS.md) menjelaskan hasil dan batas pengukuran. Waktu pergantian set mengukur pekerjaan lokal di Godot. Waktu masuk pasien mengukur jeda dari awal adegan masuk hingga pasien mulai berbicara. Keduanya berbeda dari waktu menunggu respons AI.

- [26 aksi](preview/phase3/adegan.jpg)
- [26 gestur](preview/phase3/gestur.jpg)
- [Ekspresi dan perilaku latar](preview/phase3/ekspresi.jpg)
- [Ruang tunggu dan catatan dokter](preview/phase3/perbandingan-1.jpg)
- [Konsultasi dan payung](preview/phase3/perbandingan-2.jpg)
- [Ambulans dan VIP](preview/phase3/perbandingan-3.jpg)
- [Ranjang dan UFO](preview/phase3/perbandingan-4.jpg)
