# Operasi di Windows dan Linux

## Windows tanpa GPU

Jalankan `Mulai.cmd` dari direktori proyek. Installer mengecek SHA-256 paket di `tools`, menggunakan Node yang tersedia atau Node 24.14.0 x64 portabel, lalu menjalankan npm ci dan build. Pengunduhan pertama membutuhkan internet. Pada mesin pengembangan ini Windows PowerShell 5 membatasi eksekusi berkas skrip. Gunakan launcher CMD atau PowerShell 7 sesuai kebijakan lokal. Tidak perlu mengubah execution policy, registry, System32, atau memasang driver global.

Godot dimulai menggunakan `--rendering-method gl_compatibility --rendering-driver opengl3_angle`. Periksa `data/game.log` untuk nama adaptor sebenarnya. Di mesin yang diuji, Microsoft Basic Render Driver menyediakan jalur software D3D11. Dua percobaan OpenGL native dengan DLL Mesa lokal mendeteksi llvmpipe tetapi gagal membuat jendela. Paket diagnostik tidak digunakan saat menjalankan aplikasi.

Ukuran jendela 360×640 cocok untuk desktop 1024×768. Render HUD 720×1280 tetap terpisah dari render 3D. Untuk menguji saat RDP tidak menyediakan speaker, setel `RS_MUTE=1`. Godot akan menggunakan driver audio Dummy dengan mixer internal. Integrasi perekaman membaca frame dan bus Master, sehingga tidak merekam desktop atau mikrofon. Logoff, perubahan driver virtual, penguncian dan disconnect RDP dapat menghentikan proses atau pemutakhiran gambar. Lakukan uji setelah reconnect sebelum mengandalkan server Windows tanpa pengawasan.

## Linux x86-64

Target Debian atau Ubuntu dengan systemd, akses apt dan akun aplikasi non-root. Salin sumber proyek, lockfile dan font. Jangan salin direktori tools, node_modules, data, atau kredensial Windows. Jalankan setup sebagai pemilik proyek yang dapat memakai sudo, atau siapkan paket sebagai administrator terlebih dahulu. Sesuaikan nama paket jika distribusi berbeda.

```bash
cd /opt/rs-sehat-kagak
bash setup-linux.sh
cp -n .env.example .env
chmod 600 .env
chmod 700 data
LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe xvfb-run -a glxinfo -B
bash start-production.sh
```

Periksa keluaran glxinfo untuk llvmpipe dan dukungan OpenGL 3.3 atau lebih tinggi. Launcher membatasi LLVMpipe ke tiga thread, menjalankan PulseAudio jika diperlukan, membuat null sink `rsvirtual`, lalu memulai Xvfb 900×1440 dengan GLX dan Godot di koordinat 0,0. Tampilan dan audio privat wajib tersedia untuk rute ini. Xvfb khusus Linux. Dashboard diakses melalui SSH port forwarding, misalnya `ssh -N -L 3210:127.0.0.1:3210 operator@host`, lalu buka http://127.0.0.1:3210 dengan token admin melalui kanal privat. Pertahankan host dan nomor port pada browser agar pemeriksaan Origin cocok.

### systemd

Sediakan user dan grup sistem `rsstudio` dengan home `/var/lib/rsstudio`. Salin proyek yang sudah dibangun ke `/opt/rs-sehat-kagak`. Pastikan user layanan bisa membaca kode, runtime, file .env dan menulis data. Pasang unit hanya setelah uji interaktif berhasil.

```bash
sudo install -d -o rsstudio -g rsstudio -m 0700 /opt/rs-sehat-kagak/data
sudo install -m 0644 config/rs-sehat-kagak.service /etc/systemd/system/
sudo install -m 0644 config/logrotate.conf /etc/logrotate.d/rs-sehat-kagak
sudo systemctl daemon-reload
sudo systemctl start rs-sehat-kagak
sudo journalctl -u rs-sehat-kagak -f
```

Untuk autostart layanan setelah boot gunakan `sudo systemctl enable rs-sehat-kagak`. Ini memulai studio lokal dengan DEMO=0. TikTok dan FFmpeg masih memerlukan perintah operator baru. Unit mengatur restart saat gagal dan membatasi percobaan. Periksa `curl -fsS http://127.0.0.1:3210/health`, `data/game.log` dan FPS sebelum siaran. Bila menjalankan sebagai layanan, gunakan `systemctl stop`. Pastikan runtime PulseAudio dapat menulis di HOME dan XDG_RUNTIME_DIR serta ALSA/PipeWire tidak berebut perangkat. Mode capture internal dapat berjalan tanpa perangkat fisik.

### Perekaman dan siaran

Buka Ringkasan → Rekam lokal. Tunggu dua episode. Tekan Hentikan output, tunggu finalisasi, lalu buka `data/rekaman-*.mp4`. Periksa dengan `ffprobe -hide_banner berkas.mp4`. Mode ini memakai frame MJPEG dan PCM floating-point stereo dari Godot, dua pipe FFmpeg, libx264 dua thread, AAC, dan clock audio. Jika gambar melambat, frame terakhir dapat diulang. Statistik FPS renderer berbeda dari jumlah frame pada berkas. Saat renderer terputus, encoder dihentikan.

Alternatif diagnostik Linux untuk capture tampilan dan audio sistem virtual pada proses yang mewarisi DISPLAY, XAUTHORITY, PULSE_SINK dan XDG_RUNTIME_DIR yang sama dengan Godot adalah sebagai berikut. Pastikan hanya jendela Godot ada di area yang ditangkap.

```bash
ffmpeg -f x11grab -video_size 720x1280 -framerate 15 -i "${DISPLAY}+0,0" \
  -f pulse -i rsvirtual.monitor -c:v libx264 -threads 2 -preset ultrafast \
  -pix_fmt yuv420p -g 30 -b:v 2400k -c:a aac -b:a 128k data/probe-linux.mp4
```

Gunakan server RTMPS yang Anda kuasai. Daftarkan hostname persis di RTMP_HOSTS dalam .env, restart, masukkan URL tanpa key pada Performa, lalu isi stream key di kolom terpisah. Pilih FPS encoder sesuai kapasitas, preset ultrafast dan keyframe dua detik sebagai awal. Uji lokal yang selesai harus tercatat. Mulai siaran memerlukan klik dan konfirmasi. Koneksi ulang hanya berlaku selama sesi yang dimulai operator. Hentikan output membatalkan retry. FFmpeg menerima tujuan di argumen proses, sehingga administrator OS atau pembaca daftar proses dapat melihat tujuan. Pisahkan akun OS, batasi akses proses dan jangan publikasikan diagnostik proses mentah.

### Pemeliharaan

- Pantau CPU host, FPS, keterlambatan, error provider, ruang disk dan durasi episode. Rekaman dan backup perlu kebijakan retensi operator. Log aplikasi dibatasi 3.000 entri dan log Godot memakai konfigurasi logrotate yang disertakan.
- Gunakan Log aktivitas → Backup untuk membuat snapshot SQLite konsisten. Salin ke penyimpanan privat terenkripsi. Simpan token dan kunci secara terpisah dari snapshot.
- Pemulihan dilakukan dengan layanan berhenti. Arsipkan seluruh direktori data lama, buat direktori data kosong dengan izin 0700, salin snapshot menjadi clinic.sqlite, pulihkan token dan local.secrets yang sesuai, lalu jalankan lagi. Hindari memakai file WAL atau SHM lama bersama snapshot. Cache boleh kosong, bundle yang kehilangan WAV disiapkan ulang.
- Saat tes panjang, uji juga reboot, putus jaringan, kehabisan ruang, dan pergantian host suara. Belum ada uji ketahanan 24 jam pada VPS.

Rujukan teknis mencakup [Mesa LLVMpipe](https://docs.mesa3d.org/drivers/llvmpipe.html), [perangkat capture FFmpeg](https://ffmpeg.org/ffmpeg-devices.html), [Godot AudioEffectCapture](https://docs.godotengine.org/en/stable/classes/class_audioeffectcapture.html) dan [rilis Godot](https://github.com/godotengine/godot-builds/releases/tag/4.8-stable).
