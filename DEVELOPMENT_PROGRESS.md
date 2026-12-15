# Catatan implementasi

## Demo lengkap 28 pasien · 15 Desember 2026

- Godot 4.8 Compatibility dengan ANGLE merekam 25 varian dan tiga respons `GENERAL` di bab 2, 27 dan 28. Dua keluhan tentang hari Senin menghasilkan rontgen dompet di bab 1 dan ranjang tanpa rem di bab 3. Server HTTP simulasi mengirim respons yang telah disiapkan ke jalur Ollama. Suara memakai MockTTS. Rekaman ini menunjukkan pemutaran skenario tanpa mengukur kemampuan model asli memilih cerita.
- Bagian akhir direkam ulang setelah ada selisih durasi bicara di bab 25. Pemeriksaan akhir mencakup 58 giliran suara, 58 penguncian kamera, 28 stempel dan tujuh lokasi. Berkas lokal `Demo-Lengkap-28-Pasien.mp4` memuat 16.456 frame selama 548,53 detik. Versi `Langsung-Aksi-28-Pasien.mp4` memuat 6.839 frame selama 227,97 detik. Keduanya memakai H.264 720 × 1280 pada 30 fps dengan audio AAC.

## Pemilihan adegan oleh Ollama · 15 Desember 2026

[Alur dan contoh respons](docs/DIRECTION.md#pemilihan-adegan-oleh-ollama) · [Panduan tiap varian](backend/src/ai/selection.ts) · [Uji pemilihan dan antrean](tests/semantic.test.ts)

- Ollama dan provider kompatibel OpenAI mendapat katalog 25 adegan dengan pilihan yang tersedia sesuai hasil konsultasi. Dalam satu respons model memilih tindakan dan varian, menulis ucapan dr. Bimo dan memberi julukan komedi untuk kartu. Pemilihan otomatis pada jalur model tidak memakai undian atau syarat kata kunci. Gift dan tombol manual tetap dapat meminta tindakan khusus. MockAI tetap berjalan tanpa koneksi.
- Bila model memilih `GENERAL`, ucapan dan diagnosis dari model tetap dipakai. Adegan mengikuti status pasien dan dialog tambahan memakai versi netral. Jika model gagal atau memberi dua respons yang ditolak, konsultasi biasa memakai respons lokal dan adegan umum yang tersedia. Saat tidak ada adegan yang boleh diputar, konsultasi tetap selesai di ruang periksa.
- Antrean memesan adegan setelah respons diterima dan memeriksa kembali aturan pemutaran ketika pasien maju. Paket lama disiapkan ulang tanpa mengubah status pasien saat model aktif. Panel **Provider AI** memperlihatkan hasil untuk masing-masing status tanpa mengubah antrean.
- `npm test` lulus 56 tes, termasuk 59 pasangan varian dan hasil, bahasa gaul tanpa kata kunci, keluhan dengan beberapa topik, koreksi JSON, jalur aman, perpindahan antrean dan pemulihan paket lama. `npm run build` lulus. Godot 4.8 memeriksa sintaks `scene_lines.gd` dengan `--check-only`.
- Chrome menguji panel Provider AI untuk ketiga status serta lebar layar 390 piksel. Uji integrasi dan panel menggunakan server HTTP lokal yang meniru respons Ollama. Layanan Ollama lokal dan kunci cloud tidak tersedia saat pengujian, sehingga kualitas pemilihan oleh model asli belum diukur.

## Kecocokan cerita di 25 episode · 15 Desember 2026

[Cuplikan tiap bab](docs/preview/phase4/cerita.jpg) · [Waktu dan pengukuran](docs/benchmarks/cerita.json) · [Daftar keluhan dan akhir cerita](docs/DIRECTION.md#demo-lengkap-25-episode)

- Setiap varian punya contoh keluhan, ucapan Bimo dan diagnosis di katalog bersama. Panggilan juga punya kalimat telepon. Pratinjau Studio, galeri Godot, simulasi tindakan dan demo lengkap menggunakan contoh tersebut. Dialog selama aksi mengikuti konteks. Ambulans mini mengenakan biaya bagasi untuk sepatu, sementara pasien yang lupa pulang dari kantor meninggalkan sepatu yang masih lembur.
- Pemilih otomatis memeriksa kecocokan sebelum mengundi varian. Komentar tanpa kecocokan khusus masih bisa mendapatkan reaksi umum sesuai hasil server. Jika tindakan dipicu gift atau dipilih manual, dokter mempertahankan topik keluhan. Antrean READY dari versi sebelumnya disiapkan lagi tanpa mengundi ulang hasil.
- Permintaan ke Ollama menyertakan maksud adegan dan kalimat telepon yang sudah diucapkan bila ada. Tanggapan atau diagnosis yang jelas melenceng memicu satu kesempatan koreksi dalam batas dua permintaan. Pengujian memakai server HTTP lokal yang meniru respons Ollama. Kualitas respons model cloud untuk komentar baru belum diukur.
- `npm test` lulus 48 tes dan `npm run build` lulus. Satu uji koneksi monitor sempat melewati tenggat saat pemrosesan video berlangsung bersamaan. Pengujian ulang terpisah lulus tanpa perubahan tenggat. Cakupan meliputi 59 pasangan varian dan hasil yang diizinkan, 333 kombinasi komentar, hasil dan undian, serta 13 tombol tindakan pada dua batas panjang komentar.
- Godot 4.8 Compatibility dengan ANGLE menuntaskan galeri dengan `RS_VERIFY 25 errors=0`. Simulasi MockAI dan MockTTS menyelesaikan 52 giliran suara. Kamera terkunci selama 6.560 frame dialog. Untuk setiap bab, pemeriksaan visual membandingkan keluhan, jawaban, kartu berstempel dan akhir adegan. Renderer rata-rata 29,79 fps dengan rentang 8–31 fps. Sinkronisasi mengulang 61 frame dan melewati 518 frame.
- FFprobe memeriksa 25 bab di rekaman lengkap (491,71 detik) dan versi langsung aksi (209,50 detik). Keduanya berupa H.264 dan AAC pada 720 × 1280, 30 fps. Tidak terdeteksi layar hitam atau gambar beku selama 0,75 detik ke atas. Uji Chrome mencakup 25 panel Studio, isi catatan konsultasi dan navigasi kedua video di pemutar lokal.

## Alur keluhan dan radiologi · 15 Desember 2026

[Enam adegan revisi](docs/preview/phase4/alur.jpg) · [Profil 25 episode](docs/benchmarks/alur.json) · [Cara merekam](docs/DIRECTION.md#demo-lengkap-25-episode)

- Keluhan tentang kepala atau pujian mengantar pasien ke cermin. Pujian suster membuat kepala pasien membesar, lalu ia tersangkut di pintu. Pasien yang membawa catatan menyerahkannya ke dokter sebelum kertas terurai. Dialog dokter, arahan untuk Ollama dan balon percakapan mengikuti urutan ini.
- Dokter menunjuk pintu sesudah stempel. Pasien berdiri, keluar lewat pintu dan disambut suster di radiologi. Pasien naik ke alat sebelum pemindaian dimulai. Ayam, dompet, game dan hati punya percakapan suster dan pasien masing-masing. Balon percakapan mengikuti gerakan tanpa menambah antrean suara.
- Joget di luar dan UFO dihapus dari katalog, pratinjau dan demo. Paket lama yang menunggu dipersiapkan ulang dengan hasil semula. Pengujian mencakup penyaringan keluhan, migrasi pengaturan dan peluang munculnya semua 25 varian.
- Seluruh 42 tes Node dan build TypeScript/Vite lulus. Galeri visual Godot 4.8 Compatibility melalui ANGLE memeriksa 18 titik waktu di masing-masing dari enam adegan revisi dan satu putaran seluruh katalog. Log menunjukkan `RS_VERIFY 6 errors=0` dan `RS_VERIFY 25 errors=0`.
- Rekaman simulasi kedua selesai setelah perekam pertama berhenti saat episode ketujuh. Pada rekaman lengkap, seluruh 52 giliran suara MockTTS selesai dengan kamera terkunci selama 6.562 frame dialog. Setiap episode memutar satu efek cap. Simulasi memakai MockAI. Renderer rata-rata 29,75 fps dengan rentang 21–31 fps. Saat menyelaraskan gambar ke audio, perekam mengulang 26 frame dan melewati 1.423 frame.
- Video lengkap (459,38 detik), enam revisi (131,24 detik) dan versi langsung aksi (197,97 detik) memakai H.264 dan AAC pada 720 × 1280, 30 fps. FFprobe memeriksa nama dan jumlah bab di ketiganya. Pemeriksaan video lengkap dan langsung aksi tidak menemukan layar hitam atau gambar beku selama 0,75 detik ke atas. Uji Chrome mencakup 25 bab di kedua mode, empat pintasan masuk radiologi dan pencarian.

## Demo lengkap dan pemilihan adegan · 14 Desember 2026

[Cuplikan semua varian](docs/preview/phase4/semua-adegan.jpg) · [Profil 27 episode](docs/benchmarks/semua-adegan.json) · [Cara merekam versi terkini](docs/DIRECTION.md#demo-lengkap-25-episode)

- Mode `--full` memulai rekaman dengan Kepala jumbo. Seluruh 27 varian dari 13 tindakan muncul satu kali. Bab 1–18 melengkapi sembilan varian yang sudah diperlihatkan pada demo ekspresi. Setiap bab menyertakan pasien masuk, konsultasi, diagnosis, stempel dan akhir adegan.
- Pengujian terpisah memakai pemilih cerita dengan konfigurasi bawaan. Untuk setiap varian, setidaknya satu kombinasi keluhan, hasil dan nilai undian dapat memilihnya tanpa gift atau perintah tindakan. Kepala jumbo diuji dengan ketiga hasil, pada kedua sisi batas jeda 60 detik dan saat peluang langka nol. Total 40 tes Node dan build TypeScript/Vite lulus.
- Rekaman Godot 4.8 Compatibility dengan ANGLE di Windows, MockAI dan MockTTS berlangsung 476,75 detik. Semua 56 giliran audio selesai. Kamera terkunci selama 6.595 frame dialog dan pemeriksaan mendeteksi tepat satu bunyi cap per episode. Renderer perangkat lunak rata-rata 29,78 fps, dengan rentang 20–31 fps. Saat sinkronisasi, 21 frame diulang dan 478 dilewati.
- FFprobe memeriksa nama dan jumlah bab di video lengkap (14.302 frame) serta versi langsung aksi (5.678 frame). Keduanya memakai H.264 dan AAC pada 720 × 1280, 30 fps. Pemeriksaan mencakup gambar awal dan akhir setiap potongan serta navigasi seluruh bab di Chrome. Pemutar lokal diuji pada lebar 320 hingga 1.360 piksel.

## Ekspresi, interaksi dan kejutan suster · 14 Desember 2026

[Sembilan cuplikan dari game](docs/preview/phase4/ekspresi.jpg) · [Profil rekaman](docs/benchmarks/ekspresi.json) · [Cara menguji](docs/DIRECTION.md#dua-kejutan-suster-dan-scan-dompet)

- Saat stempel berbunyi, pasien terkejut lalu merayakan hasil sembuh, memegang pelipis untuk rawat inap atau mencari pintu keluar untuk rujukan. Orang dalam antrean ikut melirik tanpa berjalan. Gerak mata dan tangan dokter mengikuti botol serta berkas saat telepon direktur.
- Suster menggelindingkan tablet yang dipakai pasien untuk tidur. Di adegan suntikan, pasien lari menangis lalu kembali untuk menitipkan absen. Pada rontgen dompet, struk menjelaskan kenapa saldo habis. Semua dialog tambahan ini memakai balon dengan waktu tetap. Pemilihan hasil dan pembuatan diagnosis tetap di server.
- Pasien dan suster saling melirik saat ranjang meluncur. Awan ikut berteduh di bawah payung. Kipas VIP menerbangkan mahkota ke kepala suster atau menempelkan tagihan ke wajahnya, sesuai varian. Kedua adegan VIP diuji dengan satu dan dua suster.
- Di Windows, Godot 4.8 Compatibility dengan ANGLE lulus uji 10 kartu, galeri 27 varian dan pemeriksaan 21 waktu per varian untuk tablet, suntikan dan dompet. Seluruh 38 tes Node dan build TypeScript/Vite lulus. Tes migrasi mencakup daftar tindakan penuh, daftar khusus dan pengaturan lama tanpa data sinematik.
- Sembilan episode MockAI dan MockTTS direkam dalam MP4 H.264 720 × 1280 pada 30 fps. Renderer perangkat lunak memakai lebar 3D 360 piksel dan kanvas 576 × 1024. Kecepatan rata-rata 29,82 fps dengan rentang 26–31 fps. Profil mencatat 3 frame diulang dan 173 dilewati saat sinkronisasi. Seluruh 19 giliran audio selesai. Kamera terkunci selama 2.621 frame dialog dan tiga avatar siap pada 179 dari 179 sampel.
- FFprobe membaca sembilan bab dan selisih durasi audio dengan gambar sekitar 13 milidetik. Pemeriksaan video menemukan dua jeda gerak singkat saat pasien melihat tablet dan sebelum pintu VIP terbuka. Pada rekaman resolusi penuh, kedua bagian itu tidak menunjukkan rangkaian panjang frame identik. Pemutar perbandingan lokal diuji di Chrome untuk sembilan pasang cuplikan, putar lambat, geser waktu dan lebar layar 320 hingga 1.280 piksel.

## Rujukan ambulans · 14 Desember 2026

[Enam cuplikan dari game](docs/preview/phase4/rujukan.jpg) · [Profil tujuh episode](docs/benchmarks/rujukan.json) · [Uji visual](docs/DIRECTION.md#gerak-dan-rekaman)

- Suster menunjuk ambulans, menekuk lutut, menyangga kaki dan bahu pasien dengan kedua tangan, lalu melontarkan pasien yang meronta ke kasur. Pasien tetap berukuran sama. Suspensi mobil memantul saat pasien mendarat. Pada varian mini, mobil membesar untuk menerima pasien lalu kembali kecil setelah pintu menutup.
- Sepatu pasien terlepas, berputar dan mendarat di tangan suster. Ia berhenti sebentar, melirik sepatu lalu mengejar ambulans. Kamera dinamis memakai lima sudut. Kamera tetap bisa menampilkan seluruh gerakan dari satu posisi. Balon dialog dan efek suara mengikuti waktu gerakan tanpa panggilan suara tambahan.
- Galeri Godot 4.8 Compatibility dengan ANGLE di Windows lulus untuk 26 varian. Uji khusus ambulans normal dan mini memeriksa 27 waktu per varian, termasuk kontak tangan saat mengangkat, kaki saat pintu menutup dan sepatu ketika berlari. Uji VIP sempat menemukan satu ayunan balik terlalu dekat ke suster. Sesudah posisi kipas digeser ke arah pasien, kedua varian VIP lulus dengan satu dan dua suster.
- Sebanyak 37 tes Node dan build TypeScript/Vite lulus. Di Chrome, lima pasangan cuplikan lokal berhasil dimuat dan diputar. Pemeriksaan mencakup kecepatan 0,5×, geser waktu, dan lebar layar 390 piksel.
- Demo MockAI dan MockTTS direkam sebagai MP4 H.264 720 × 1280 pada 30 fps dari viewport 360 × 640. Renderer perangkat lunak rata-rata 29,22 fps dengan rentang 21–31 fps. Profil mencatat 44 frame diulang dan 79 dilewati untuk sinkronisasi. Kamera terkunci selama 2.136 frame dialog. Seluruh 15 giliran audio selesai dan tiga avatar siap dalam 115 dari 115 sampel.

## Gerak 30 fps, ekspresi dan aksi VIP · 14 Desember 2026

[Enam cuplikan dari game](docs/preview/phase4/aksi-30fps.jpg) · [Profil tujuh episode](docs/benchmarks/aksi-30fps.json) · [Panduan pengujian](docs/DIRECTION.md#gerak-dan-rekaman)

- Godot dan FFmpeg menargetkan 30 fps mulai profil LOW. Godot dapat memproses tiga JPEG sekaligus dan mengirim sesuai urutan. Server menyesuaikan jumlah frame dengan sampel audio. Monitor menerima gambar lewat WebSocket admin saat panel terlihat. Di Chrome pada Windows, 42 gambar selesai dimuat dalam 1,7 detik, sekitar 24,7 fps.
- Blush dihapus dari semua avatar. Alis, kelopak, arah pandang, keringat dan reaksi mulut mengikuti emosi. Posisi gagang telepon dihitung sesudah kepala bergerak, lalu telapak tangan mengikuti gagang. Pemberian vitamin memakai sudut berbeda sebelum dan sesudah perpindahan botol.
- Kamera ranjang tetap. Letak tangan pasien mengikuti sisi tubuh. Awan menyelinap di bawah payung. Tangisan memancar dari kedua mata. Pasien meronta saat diangkat dan masuk ke ambulans dengan kepala di depan. Roda kursi VIP berputar pada porosnya. Suster menghadap pasien dan mengayunkan kipas di samping pipinya. Garis angin bergerak ke arah pasien dan mahkota ikut bergoyang. Balon memakai nama pasien dan teks tetap tanpa memanggil AI atau TTS tambahan.
- Musik bawaan 22%, efek 74%, redaman saat dialog 38%. Bunyi cap, trombon empat nada, rengekan, dorongan, sirene dan kipas disintesis di game. Musik mulai sekali untuk tujuh episode.
- 37 tes Node, build TypeScript/Vite dan uji sembilan tampilan Chrome lulus. Godot 4.8 Compatibility dengan ANGLE di Windows memeriksa 26 varian tanpa galat posisi. Uji tambahan dua varian VIP dengan satu suster memeriksa kontak tangan dan posisi kipas di layar.
- Demo lokal MockAI dan MockTTS memakai viewport 3D 360 × 640 dan MP4 H.264 720 × 1280 pada 30 fps. Renderer perangkat lunak rata-rata 28,01 fps, rentang 19–31. Kamera terkunci selama 2.056 frame dialog. Semua 15 giliran suara selesai. Tiga avatar siap dalam 106 dari 106 sampel saat tindakan.
- Di tujuh adegan tindakan, encoder mengulang 6 dari 1.349 frame. Hingga episode terakhir selesai, 149 frame diulang dan 57 dilewati. Dalam lima detik mulai 0,25 detik setelah ranjang muncul, FFmpeg mempertahankan 150 dari 150 gambar, sebelumnya 56 dari 125. Perbandingan memakai filter `scale=288:512,mpdecimate=hi=480:lo=144:frac=0.025`. Hasil ini mengukur perbedaan gambar pada sampel gerak. Ekspresi dan pengambilan gambar juga berubah.
- Video lengkap 141,73 detik, 7 bab, selisih durasi audio dan video di bawah 2 ms. FFmpeg tidak mendeteksi layar hitam atau gambar beku selama 0,65 detik. Audio terukur −18,4 LUFS dengan puncak −1,6 dBTP. Cuplikan aksi 50,33 detik dan VIP 8,07 detik memakai kecepatan asli.
- TikTok, RTMP dan suara provider asli tidak diaktifkan selama pengujian. Video lokal berada di luar Git.

## Diagnosis komedi di kartu pasien · 14 Desember 2026

[Contoh tiga kartu](docs/preview/phase4/diagnosis.jpg) · [Profil rekaman](docs/benchmarks/diagnosis.json) · [Aturan kartu dan cara menguji](docs/DIRECTION.md#kartu-pasien)

- Ollama menerima satu keluhan yang sudah disaring dan terlihat di layar. Dalam satu respons, model menulis dialog dokter dan diagnosis komedi. Diagnosis hanya muncul di kartu, maksimal dua baris. Setelah 0,66–1,02 detik stempel turun. Pengaturan durasi menentukan waktu membaca sesudah cap turun.
- Jalur aman tetap melewati model dan kartu. Jika respons tidak lolos pemeriksaan panjang dialog atau diagnosis, server memberi satu kesempatan untuk memperbaiki seluruh respons. Judul adegan lama yang tersimpan pada paket READY diproses ulang dengan hasil permainan yang sama. Prompt kustom tetap tersimpan.
- 34 tes Node dan build TypeScript/Vite lulus. Server HTTP uji meniru respons Ollama untuk memeriksa label yang dihasilkan, satu koreksi, kegagalan berulang, jalur aman, jumlah permintaan dan teks yang dibacakan. Kunci Ollama Cloud belum tersedia di lingkungan ini, sehingga belum ada penilaian kualitas keluaran model cloud.
- Uji grafis Godot dengan ANGLE lulus untuk tiga hasil, nama panjang, foto profil dan jalur aman. Uji dashboard menemukan perubahan susunan antrean di tengah dialog. Setelah posisi dan pembatas dipindahkan bersamaan saat pergantian antrean, uji sembilan tampilan di Chrome dan pemeriksaan Godot lulus.
- Demo lokal MockAI dan MockTTS berdurasi 137,16 detik dengan tujuh pasien. Kasus saldo lima ribu dimulai sekitar menit pertama dan tersedia juga dalam cuplikan 14,72 detik. Semua 15 giliran suara selesai. Kamera diperiksa selama 1.805 frame dialog. Rata-rata renderer 24,99 fps, penghitung frame terlewat 4, dan avatar siap 99 dari 99 sampel saat tindakan. FFmpeg tidak menemukan layar hitam atau gambar beku selama 0,65 detik atau lebih.

## Stempel kartu pasien · 14 Desember 2026

[Ketiga hasil dalam rekaman game](docs/preview/phase4/kartu-pasien.jpg) · [Profil demo](docs/benchmarks/kartu-pasien.json) · [Cara menguji](docs/DIRECTION.md#memeriksa-kartu)

- Seperti pada bagian 00:24 dan 01:30 di video acuan pengguna, kartu menyisakan ruang untuk reaksi wajah. Nama akun, nomor dan potret muncul lebih dahulu. Stempel bundar dengan pita miring mendarat di kanan bawah dan berbunyi sekali. Hasil mengikuti server. Pasien yang belum sembuh mendapat cap Rawat Inap atau Dirujuk.
- Uji grafis Godot 4.8 di Windows dengan ANGLE memeriksa tiga hasil, nama 32 karakter, penggunaan foto yang tersedia dan jalur aman. Enam skenario lulus. Uji antrean memeriksa kesesuaian nomor, nama, hasil dan penghitung setelah pasien selesai. Seluruh 31 tes Node dan build TypeScript/Vite lulus.
- Rekaman simulasi MockAI dan MockTTS memuat tujuh episode selama 131,61 detik. Tiga kartu pertama muncul pada 00:12,35, 00:30,47 dan 00:49,51. Setiap kartu berbunyi sekali di antara fase hasil dan tindakan. Semua 15 giliran suara selesai. Pemutar memeriksa kunci kamera pada 1.809 frame dialog dan mencatat rata-rata 24,83 fps. Ketiga avatar berikutnya siap pada 100 dari 100 sampel selama tindakan.
- Demo memakai pengaturan Hasil 1,08 detik. Pada tiga kartu, FFmpeg mendeteksi gerakan yang sangat kecil selama 0,68–0,76 detik ketika stempel sudah terbaca. Log renderer tetap mencatat 26–27 frame per kartu. Tidak terdeteksi layar hitam. Demo lengkap dan cuplikan 20,28 detik disimpan lokal.

## Konsultasi · 14 Desember 2026

[Perbandingan rekaman](docs/preview/phase4/konsultasi.jpg) · [Data pengujian](docs/benchmarks/consultation.json) · [Cara merekam](docs/DIRECTION.md)

- Acuan dari pengguna adalah `hrdcontohlive.mp4`. Pada 00:10, 00:33 dan 01:13 lengan, kursi dan antrean masih terlihat. Pada 00:14–00:22 dan 01:19–01:23 pewawancara memegang berkas dan pena selama menjawab. Versi klinik memakai sudut yang lebih lebar. Bimo dapat memegang rekam pasien dan menggerakkan pena. Pada giliran pasien, meja keluar dari bingkai sehingga badan dan posisi duduk terlihat.
- Antrean bergeser saat pergantian pasien. Saat percakapan, setiap orang menunggu di posisinya. Animasi mandiri di studio tetap bisa diuji. Suster yang berkeliling di latar sudah dihapus. Staf tetap hadir saat tindakan membutuhkannya.
- Mata, alis, mulut dan tangan mengikuti ucapan. Bimo biasanya menanggapi keluhan dengan tenang dan sedikit lelah, lalu menjadi sigap saat direktur menelepon. Penggunaan suara dan penyedia TTS tetap sama. Waktu vokal merupakan perkiraan dari kata dan durasi audio.
- Pemilih adegan mempertimbangkan isi keluhan di dalam kelompok yang sudah memenuhi aturan permainan. Contohnya pasien yang kalah terkenal dari kucingnya mendapat giliran tampil. Kejutan di balik tirai tetap disimpan sampai setelah hasil pemeriksaan.
- Uji Godot grafis dengan ANGLE di Windows mencatat 15 giliran dan 1940 frame dialog. Lebar wajah tanpa rambut atau aksesori pada awal tiap giliran berkisar 40–51% dari layar. Uji setiap frame memeriksa posisi kamera, antrean, balon, properti obat dan pegangan telepon saat menjawab. 15 klip audio selesai. Tiga avatar siap tampil pada 91 dari 91 sampel selama tindakan.
- Demo lokal menampilkan 6 konsultasi biasa dan satu panggilan VIP dengan MockAI dan MockTTS. FFmpeg menyalin video dan suara asli, lalu menambahkan tujuh bab. Rata-rata renderer 24.91 fps. Semua 30 tes Node dan build TypeScript/Vite lulus. Chrome memeriksa sembilan tampilan, simulasi hadiah, pengaturan yang tersimpan, dan ukuran layar kecil. Godot memeriksa 26 variasi adegan, 50 contoh akting dan 18 posisi duduk tanpa galat. FFmpeg tidak mendeteksi layar hitam atau gambar membeku selama 0,65 detik atau lebih.

## Phase 4 Hotfix · 14 Desember 2026

[Pengaturan dan cara mengulang uji](docs/DIRECTION.md) · [Profil rekaman dan pemeriksaan tiap giliran](docs/benchmarks/phase4-hotfix.json)

### Acuan dan implementasi

- Berkas bernama `1001475660.mp4` tidak ditemukan. Acuan HRD yang tersedia adalah `hrdcontohlive.mp4` dari pengguna. Pada 00:10–00:12 pelamar tampak sendiri. Pada 00:14–00:22 serta 01:18–01:28 sudut pewawancara tetap stabil. Sekitar 01:45–02:08 dering mendahului dua percakapan terpisah dan hasil VIP. Pada demo fase 4 lama sekitar detik 6 dan 16, pembicara dan sudut kamera tidak cocok.
- Kamera memilih satu sudut sebelum suara mulai dan menyimpan dua sudut terakhir masing-masing pembicara. State percakapan menahan kamera dan balon sampai suara selesai dan jeda baca berakhir. Hasil tampil sebelum aksi. Animasi yang mengiringi dialog tidak mengendalikan kamera.
- Prompt bawaan diperbarui, prompt suntingan dipertahankan. Semua 26 variasi mendapat respons mock singkat. Pemeriksaan kata, panjang dan lebar baris berlangsung sebelum TTS. Permintaan ulang dibatasi sekali. AI dan Laras diuji dengan server HTTP lokal. Demo menggunakan MockAI dan MockTTS eSpeak NG, sehingga kualitas GPT-OSS dan Laras belum diukur.
- Panggilan direktur memiliki dua audio dokter dengan dua tujuan percakapan. Uji gambar pertama memperlihatkan gagang terangkat di luar jangkauan tangan yang terlihat. Sudut kini beralih dari meja ke dokter sebelum ia meraih gagang. Tangan tetap memegang gagang selama berbicara. Setelah gagang diletakkan, dokter berbicara kepada pasien.

### Hasil verifikasi

- `npm test` lulus 28 tes dan `npm run build` berhasil. Chrome melewati sembilan tampilan, uji pratinjau, simpan dan muat ulang, antrean, gift, HARD serta AI/TTS dalam simulasi. Galeri Godot Windows ANGLE memeriksa 26 variasi dengan nol kesalahan posisi.
- Video lokal `RS Sehat Kagak - Phase 4 Hotfix/RS-Sehat-Kagak-Phase4-Hotfix.mp4` berisi 6 pasien biasa dan 1 panggilan VIP. Ketujuh bab memakai H.264 dan AAC pada 720 × 1280, 25 fps, kecepatan asli. Durasi episode 13.746–25.17 detik. Panggilan dimulai pada detik 109.865 dan aksi VIP pada detik 122.125.
- Semua 15 suara selesai melalui sinyal pemutar. Sepanjang 1908 frame dalam 15 giliran, setiap kunci mempertahankan sudut, transformasi, bidang pandang dan baris balon. Pemeriksaan mencakup ukuran teks dengan fon Godot, kemunculan kata dan titik pegangan telepon. Tiga avatar siap dalam 93 dari 93 sampel saat aksi berlangsung. Musik dimulai 1 kali dan berulang 3 kali, dengan 30 transisi redaman.
- Pada renderer perangkat lunak ANGLE, rata-rata 24.8 fps, terendah 20 fps. Penghitung frame terlambat 26, hambatan enkoder 9. FFmpeg tidak mendeteksi layar hitam atau gambar membeku selama 0,65 detik ke atas. Audio terukur −17,8 LUFS dan puncak −2,0 dBFS. Satu percobaan rekam ulang terhenti di episode pertama. Pengambilan terakhir selesai dalam satu sesi.

## Phase 4 · 14 Desember 2026

Checkpoint lokal awal `checkpoint/pre-art-010e685`. Kode fase 3 berada di `010e685`. [Panduan studio dan perbandingan](docs/DIRECTION.md) · [Data rekaman](docs/benchmarks/phase4.json)

### Audit dan keputusan visual

Saya mengekstrak 148 sampel berkala dari demo lengkap fase 3 dengan selang 2,5 detik, serta 92 sampel dari `hrdcontohlive.mp4` dengan selang dua detik. Saya juga memeriksa tangkapan perbandingan lama, galeri gestur dan cuplikan suara. Pada fase 3, sebagian wajah dan tangan tertutup meja, monitor atau kepala lawan bicara. Bidang lantai kosong dan dominasi biru muda mengurangi pemisahan area depan dan belakang. Rekaman HRD menunjukkan beberapa pilihan yang relevan untuk klinik.

| Waktu acuan | Yang terlihat atau terdengar | Penerapan di klinik |
| --- | --- | --- |
| 00:09–00:13 | Antrean berbaris di jalur berpembatas sebelum kamera berbalik ke pembicara. | Meja menghadap jalur antrean, kamera dari belakang lalu potong ke pasien. Avatar diambil dari urutan dan seed pasien berikutnya. |
| 00:15–00:23 dan 00:35–00:39 | Tiga perempat, pandangan depan, berkas terlihat di tangan, latar panel lebih gelap. | Panel teal, papan kuningan, meja kayu dan alas navy. Lapisan kamera menyembunyikan kursi dan pemain yang menghalangi bidang dekat. Sudut samping tetap memperlihatkan monitor. |
| 00:25–00:31 dan 00:53–00:59 | Perubahan penampilan, reaksi, jalan keluar dan pergantian sudut. | Gestur, gerak kursi dan benda mengikuti waktu adegan. Kamera mengikuti pemain, memakai potongan langsung ketika berpindah sisi meja. |
| 01:19–01:28 | Percakapan panjang dan lelucon tentang batas komentar. | Teks pasien terang, teks dokter navy berbingkai emas, pergantian halaman dan tatapan kamera. Teks yang tersembunyi dikecualikan dari permintaan AI. |
| 01:45–02:16 | Insert dering telepon, ekspresi saat menerima panggilan lalu lift dan rombongan. | Telepon merah, gagang bergerak ke telinga, lift beraksen emas, karpet merah, kursi, pendamping dan lambaian. |

Klip acuan memperdengarkan melodi pendek, bas, jeda dan aksen yang berlanjut di sela dialog. Pengukuran EBU R128 memberi sekitar −14,3 LUFS dan LRA 6,1 LU untuk acuan, −17,7 LUFS dan LRA 14,6 LU untuk demo lama. Seluruh musik dan efek fase ini disintesis untuk proyek. Tidak ada cuplikan, audio atau model HRD dalam distribusi.

### Uji prototipe sebelum lokasi lain

Prototipe lokal **83,13 detik** memuat Tio, Mira dan Yuda. Keenam klip suara selesai. Saya meninjau 54 bingkai sepanjang rekaman dan mendengarkan bagian awal, putaran musik sekitar detik 39 dan telepon menjelang akhir. Angka rata-rata 24,88 FPS. Pola percakapan dan waktu per episode sudah terbaca, termasuk jeda sebelum telepon dan punchline berkas panjang. Timbre suara mock masih mekanis. Dibanding acuan, antrean awal terdesak ke tepi kanan, tangan dokter berada terlalu dekat ke balon dan keluhan kedua bertahan sekitar 9,4 detik di satu sudut. Kamera diperlebar dari belakang antrean, titik bidik medium diturunkan untuk memperlihatkan tangan, dan pengarah bisa memberi potongan reaksi atau perubahan sudut untuk komentar panjang. Saya memeriksa hasil koreksi pada gambar Godot sebelum merampungkan set lainnya.

### Perubahan teknis

- Ruang periksa memakai susunan baru. Lima slot avatar dapat dipakai ulang, diikuti papan antrean, kursi sisi, jalur pembatas dan suster bergerak. Kegiatan latar diperbarui dengan frekuensi terbatas saat terlihat. Lokasi lainnya memakai kayu dan sage di koridor, navy di radiologi, tirai hijau lembut di ruang tindakan, furnitur pastel di rawat inap, dekorasi merah emas di VIP dan fasad terakota di luar.
- Perencanaan kamera dan akting memakai durasi masing-masing suara. Batas tindakan visual tetap terpisah. Peralihan setelah percakapan mengikuti sinyal pemutar dengan mode subtitel jika sintesis gagal. Jalur antrean, hadiah, kesulitan dan pemilihan hasil tetap di backend. Seleksi varian untuk demo berada pada skrip simulasi terisolasi.
- Teks mentah diperiksa lebih dulu. Batas grafem, piksel dan durasi pasien berlaku sebelum dokter menanggapi. Pekerjaan antar pasien berjalan di pool terbatas. Perubahan tampilan mempertahankan audio yang sudah siap.
- Mixer Godot tetap hidup lintas lokasi dengan dua musik orisinal, satu slot WAV lokal, redaman halus, limiter dan 21 pratinjau efek. Tidak ada dependensi baru. Lihat panduan untuk pengaturan impor dan regenerasi aset.

### Pemeriksaan dan pengukuran

Node 26, Windows, 6 vCPU. Godot 4.8 Compatibility memakai ANGLE melalui Microsoft Basic Render Driver. Target 25 FPS, lebar render dunia 480 piksel, hasil komposit vertikal 720 × 1280 dengan H.264 x264 ultrafast dan AAC. Rekaman berjalan memakai data lokal terpisah. Dialog dihasilkan dalam simulasi dengan penyedia mock dan eSpeak NG bahasa Indonesia.

- Semua 26 tes Node lulus, termasuk 3.000 entri antrean, perpindahan prioritas dan gift, pemulihan READY, validasi hasil, moderasi teks lengkap, batas grafem, pengukuran teks, durasi suara dan pemetaan efek. Build TypeScript dan Vite berhasil. Ada peringatan bundler untuk direktif pustaka ikon.
- Chrome menguji sembilan tampilan, layar sempit, mode HARD, simulator hadiah, kontrol kamera, impor WAV, pratinjau suara, pengaturan tersimpan dan pemuatan ulang. Uji impor dua detik teramati berulang di Godot. Pengujian kontrak penyedia eksternal berlangsung di loopback.
- Pemeriksaan gambar di Godot Windows mencakup 26 varian di empat momen per varian, 50 pose dan 18 avatar duduk. Masing-masing mencatat nol galat setelah perbaikan. Galeri sebelumnya memakai slot lama ketika berganti kelompok NPC. Saya perbaiki penerapan daftar pemeran saat pergantian uji dan masker kamera pasien pengganti dokter. Semua lokasi muncul dalam pengujian galeri. Demo pilihan menampilkan 6 lokasi.
- Hasil rekaman pilihan memuat 10 episode dan 20 klip selesai. Durasi episode rata-rata 27,97 detik dengan rentang 24,15–32,60 detik. Jeda pergantian pemain rata-rata 0,041 detik. Tiga avatar siap pada 178 dari 178 sampel selama tindakan. Ada 31 sudut kamera dan 21 jenis gestur dokter yang tercatat.
- Versi pertama menahan gambar telepon, ambulans dan cermin selama 0,72–1,12 detik. Saya menambahkan gerak kamera saat dering, lambaian suster dan gerakan membungkuk di depan cermin. Saya juga menyesuaikan musik bawaan +3,2 dB dan melembutkan desis hujan. Pada rekaman ulang saya memeriksa 80 bingkai sepanjang sepuluh episode dan mendengarkan ulang efek, musik serta transisi suara. FFmpeg memeriksa seluruh 7.033 frame pada 144 × 256. Tidak terdeteksi layar hitam atau gambar beku selama sedikitnya 0,65 detik pada ambang −50 dB. Loudness akhir −17,6 LUFS, LRA 13,7 LU, true peak −1,8 dBTP. Selisih durasi video dan audio 13 ms. Durasi MP4 4 menit 41,33 detik, 10 bab. Pemutar lokal diuji dengan pencarian, filter langka, lompat ke aksi, awal episode dan lebar 390 piksel.

| Metrik | Hasil |
| --- | --- |
| FPS Godot | Rata-rata 24,80, minimum 19, P95 25 |
| Waktu frame | 7254 sampel dengan rata-rata 40,313 ms, P95 41,67 ms dan maksimum 108,47 ms |
| Perpindahan lokasi ke frame pertama | 16 perpindahan, rata-rata 20,47 ms, P95 34,91 ms. Pemuatan pertama dikecualikan |
| Keterlambatan | 32 frame melebihi 60 ms, perkiraan 36 interval terlewat selama perekaman, 0 pemeriksaan pipa encoder tertunda |
| Mesin keseluruhan | CPU rata-rata 83,80% dan RAM terpakai 7,16 GiB |
| TTS simulasi | 26 klip termasuk prefetch, WAV pertama 583,1 ms, waktu sintesis dibagi durasi audio 0,028 |
| Musik dan efek | 1 pemutaran awal, 7 putaran, 40 perubahan status redaman suara, 28 bunyi unik |

CPU proses menggunakan selisih waktu CPU dibagi waktu pengamatan dan enam prosesor logis. Kolom RAM memakai working set. Ada 145 sampel selama FFmpeg dan Godot aktif. Chrome diuji terpisah dengan 27 sampel proses untuk dashboard. Proses Chrome lain di mesin dikecualikan dari uji dashboard.

| Proses | CPU rata-rata | CPU P95 | RAM rata-rata (MiB) | RAM puncak (MiB) |
| --- | ---: | ---: | ---: | ---: |
| Godot | 61,54% | 72,91% | 348,2 | 367,1 |
| Server Node | 1,57% | 2,47% | 144,1 | 198,7 |
| FFmpeg | 4,13% | 5,57% | 45,6 | 48,3 |
| Chrome saat uji terpisah | 8,32% | 16,85% | 584,4 | 704,3 |

Hitungan renderer sejak startup mencapai 40. Estimasi selama rekaman memakai selang frame Godot di atas 1,5 kali target. Perkiraan ini tidak bisa dijumlahkan dengan hitungan renderer atau pipa encoder. Perekam mengacu ke jam audio untuk menjaga sinkronisasi MP4 dan dapat mengulang gambar. Tidak tersedia hitungan pasti gambar unik yang dibuang oleh encoder atau platform siaran. Durasi berkas mengikuti jam audio, sedangkan waktu pengukuran proses mengikuti jam sistem.

Demo, prototipe, pemutar HTML dan berkas sebelum–sesudah lengkap disimpan secara lokal di folder RS Sehat Kagak - Phase 4 di samping repositori. Repositori menyertakan kode, aset audio orisinal, enam lembar perbandingan dan angka pengukuran. Laras, Ollama Cloud, TikTok, RTMP dan Linux VPS belum diuji langsung pada putaran ini. Beban saat siaran dengan penyedia nyata perlu diukur terpisah.

## Phase 3 · 13 Desember 2026

Saya memeriksa rekaman lengkap fase 2, tangkapan layar dan alur kode dari antrean sampai hasil. Bimo sering terlihat diam saat pasien bicara, sudut kamera menyembunyikan sebagian gerak tangan dan ruang tunggu kosong. Saya membuat checkpoint lokal `checkpoint/pre-acting-5ecdcd3` di `5ecdcd3` sebelum menerapkan perubahan di proyek yang sama. Berkas referensi HRD `1001475660.mp4` tidak ditemukan.

### Perubahan yang bisa diperiksa

| Bagian | Hasil |
|---|---|
| P0 · Karakter | Kendali prosedural bersama untuk badan, langkah, tatapan, tangan dan wajah. Ada 26 gestur, 14 ekspresi, kontak dengan benda dan gerak mulut dari amplitudo suara. Bimo mencatat dan mengangkat alis selama keluhan. Pasien merespons tanpa baris dialog tambahan. |
| P1 · Rumah sakit | Tiga slot antrean dengan seed avatar dari database, sepuluh perilaku latar, suster pembawa berkas dan pergantian di antara pengambilan gambar. Detail tempat tunggu, meja, pintu, fasad, marka jalan dan lingkungan luar tetap mengikuti komposisi vertikal. |
| P2 · Kamera dan cerita | Tujuh lokasi dan 26 varian lama. Kamera memperlihatkan telepon sebelum pindah ke lift VIP, mengikuti ranjang saat suster kehilangan pegangan dan menahan reaksi pasien saat awan ikut berteduh. Ujung adegan UFO kini menyorot suster yang terlambat tiba. |
| P3 · Komedi dan audio | Prompt Bimo dapat diedit, tujuh gaya kepribadian, pilihan gerak yang dibatasi per aksi dan rencana lokal untuk respons AI lama atau petunjuk gerak yang tidak valid. Efek audio buatan sendiri mengikuti penanda animasi. Suara dokter, pasien, efek, suasana dan musik mempunyai jalur volume masing-masing. |
| P4 · Studio | Pengaturan gerak, latar, kamera, tempo, cerita dan suara disimpan ke server. Studio bisa memutar gestur, ekspresi, perilaku NPC, varian dan kamera. Perubahan tempo dan gestur memakai ulang paket suara yang sudah siap. |

[Panduan dan perintah reproduksi](docs/ACTING.md) · [Data pengukuran dan waktu setiap episode](docs/benchmarks/phase3.json) · [Studio sinematik](docs/preview/phase3/studio.png)

### Bukti visual dan uji

- [26 aksi](docs/preview/phase3/adegan.jpg), [gestur](docs/preview/phase3/gestur.jpg) dan [ekspresi serta NPC](docs/preview/phase3/ekspresi.jpg) berasal dari keluaran grafis Godot. Perbandingan dengan video lama mencakup [pintu dan meja](docs/preview/phase3/perbandingan-1.jpg), [reaksi dan hujan](docs/preview/phase3/perbandingan-2.jpg), [ambulans dan lift VIP](docs/preview/phase3/perbandingan-3.jpg) serta [ranjang dan UFO](docs/preview/phase3/perbandingan-4.jpg).
- `npm test` lulus 21 tes termasuk aturan hasil, moderasi, pemulihan, gift pada pasien READY, migrasi, audio dan integrasi HTTP lokal. `npm run build` lulus. Vite memberi peringatan direktif modul lucide-react. Uji Chrome menjalankan sembilan tampilan, pratinjau Godot, perubahan antrean, simpan dan muat ulang serta lebar 390 piksel.
- Godot dengan tampilan grafis memeriksa 26 varian pada empat momen per varian, 18 avatar duduk dan 50 pratinjau akting. Hasil tiap galeri mencatat nol kegagalan. Pemeriksaan posisi meliputi kursi, kaki, tangan pada telepon, obat dan pegangan kursi roda serta ranjang. Sampel ini belum menjamin setiap frame bebas perpotongan pada semua kombinasi aksesori.
- Rekaman lokal ada di folder `RS Sehat Kagak - Phase 3` di samping proyek. Video ringkas 4:02 memuat 17 episode dan versi lengkap 6:09 memuat 26 episode. Keduanya H.264/AAC 720 × 1280 dengan bab. `Daftar-Adegan.html` menggunakan versi lengkap dan menyediakan pencarian, pengulangan dan lompat ke aksi. Panggilan VIP 0:51 · Payung berdua 1:05 · Ranjang tanpa rem 1:19 · Rujukan kilat 1:48 · Rujukan antargalaksi 3:43.
- Selama uji sebelumnya ada penurunan sampai 10 FPS dekat episode 19–20, dengan 61 kali penulisan tertunda pada pipa FFmpeg dalam satu putaran. Saya mengulang rekaman setelah memperbaiki respons untuk gratis ongkir dan penutup UFO. Putaran terakhir mencapai minimum 15 FPS dan menghasilkan jeda gambar selama 1,32 detik pada pasien kelima. Semua angka performa di bawah berasal dari putaran terakhir secara utuh.
- Video untuk ditonton menyambung dua putaran pada batas episode tanpa perubahan kecepatan. Episode 1–12 dan 14–15 diambil dari putaran sebelumnya. Episode 13 dan 16–26 memakai putaran terakhir, termasuk dialog kursi emas dan reaksi suster. Berkas `bab.json` mengikuti suntingan video. Berkas `profil.json` dan waktu dalam laporan benchmark mengikuti putaran terakhir sebelum penyuntingan.
- FFprobe membaca 17 dan 26 bab. Selisih durasi audio dan video masing-masing 5 dan 33 ms. FFmpeg pada salinan 144 × 256 dari 9.222 frame versi lengkap tidak menemukan layar hitam atau gambar tertahan setidaknya 0,65 dtk pada ambang −50 dB. Tingkat rata-rata audio −22,3 dB dan puncaknya −2,1 dB. Analisis tingkat audio hanya mengukur campuran suara mock dan efek.

### Pengukuran di Windows

Godot 4.8 Compatibility memakai ANGLE dan Microsoft Basic Render Driver pada 6 vCPU. Pengujian memakai executable Windows untuk menjalankan proyek langsung, lebar render 3D 480 piksel dan target 25 FPS. FFmpeg memakai x264 ultrafast dengan bitrate 3.400 kbps. Demo mengatur aksi biasa 3,75 detik dan khusus 5,35 detik, dibatasi oleh varian. Urutan dipilih untuk menunjukkan semua adegan dan akhir langka.

| Ukuran | Hasil |
|---|---|
| FPS Godot dari sampel dashboard | Rata-rata 24,71, minimum 15, P95 25 |
| Selang 9418 frame selama rekaman | Rata-rata 40,54 ms, P95 42,53 ms, terlama 533,33 ms |
| Keterlambatan | 57 frame di atas 60 ms, perkiraan 91 interval terlewat dibanding target. Pipa FFmpeg penuh pada 51 pemeriksaan |
| Lama episode | Rata-rata 14,07 dtk, rentang 12,63–15,79 dtk |
| Pergantian pasien | Jeda antarepisode 100 ms rata-rata. Pasien mulai bicara setelah 1,10 dtk rata-rata sejak masuk |
| Pindah set | 36 perpindahan sesudah pemuatan awal, rata-rata 20,39 ms, P95 40,50 ms |
| Prefetch | 220/220 sampel ketika aksi 22 pasien pertama mempunyai tiga paket siap. Jeda terpanjang ke pasien berikutnya 186 ms |
| AI mock | 26 permintaan, rata-rata 3,46 ms, P95 8,00 ms |
| TTS mock | WAV pertama selesai dalam 530,2 ms. Total waktu sintesis dan analisis 5,01 dtk untuk 204,73 dtk suara. RTF 0,0245. Cache 0/52 pada data uji baru. 52/52 pemutaran selesai |
| Host | CPU rata-rata 88,34%, RAM terpakai 6,86 GiB |

Durasi frame dihitung dari delta Godot. Target 25 FPS setara 40 ms per frame. Hitungan keterlambatan dan pemeriksaan pipa penuh dapat tumpang tindih. Perekam menyamakan waktu dengan audio dan dapat mengulang gambar terakhir, sehingga jumlah frame unik yang hilang tidak diketahui secara pasti.

| Proses saat merekam | CPU rata-rata (%) | CPU P95 (%) | RAM rata-rata (MiB) |
|---|---:|---:|---:|
| Godot sebagai game | 62,89 | 73,89 | 343,2 |
| Node server | 1,47 | 2,38 | 141,1 |
| Node lain termasuk pengendali tes | 0,11 | 0,39 | 136,7 |
| FFmpeg | 4,25 | 5,34 | 46,7 |
| Chrome dan Edge latar | 0,02 | 0,13 | 458,3 |
| Codex | 0,55 | 1,82 | 458,2 |
| Proses lain termasuk Windows | 1,76 | 7,70 | 7.360,7 |

187 sampel proses ketika Godot dan FFmpeg aktif. CPU proses dihitung dari selisih waktu proses dibagi waktu pengamatan dan enam CPU logis. Memori adalah jumlah working set dalam satu kelompok dan bisa menghitung kembali halaman bersama. Angka host berasal dari penghitung terpisah. Browser latar tetap ada, dashboard pengujian ditutup selama perekaman.

Dalam uji terpisah saat mengoperasikan dashboard, 26 sampel proses Chrome baru memberi rata-rata CPU 7,73% dan RAM 572,9 MiB. Sampel ini mencakup navigasi dan tangkapan layar otomatis. Editor grafis, game hasil ekspor dan server Laras tidak dijalankan dalam uji ini.

### Batas hasil

Tidak ada layanan Laras lokal dan referensi suara berizin yang tersedia untuk uji ini. Kredensial Ollama Cloud juga belum tersedia. Kualitas suara asli, respons cloud, latensi jaringan dan kecukupan prefetch pada layanan asli tetap perlu diuji. Skema dan permintaan HTTP diuji di loopback. Nilai WAV pertama mengukur sampai klip lengkap berhasil dibaca. Seluruh angka TTS berasal dari mock.

Linux VPS dengan LLVMpipe, hasil ekspor rilis, TikTok dan RTMP langsung belum diuji pada fase ini. Pertahankan 25 FPS sebagai target uji. Penurunan FPS yang muncul di Windows perlu diuji lagi di mesin produksi.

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
