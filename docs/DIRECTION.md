# Mengarahkan siaran · Fase 4

Buka **Studio sinematik** di dashboard. Tekan **Simpan** setelah mengubah kontrol. Uji kamera atau pratinjau dapat dipakai di simulasi dengan Godot tersambung dan perekaman berhenti.

| Tab | Pengaturan yang bisa diperiksa |
| --- | --- |
| Tampilan | Pagi, Senja, Petang, warna panel dan kursi, kayu meja, intensitas cahaya dan bayangan kontak. |
| Ruang tunggu | Tampilkan 0–5 avatar dari antrean. Pilih jalur diagonal atau lurus, pembatas dan tempo napas serta kedipan. Orang yang menunggu tetap di tempat selama konsultasi. Antrean maju saat pasien berikutnya dipanggil. Jika susunan antrean diubah saat percakapan, posisi dan pembatas berganti bersamaan dengan pergantian antrean. |
| Kamera | Bobot frontal dan peluang close-up berlaku saat memilih sudut awal. Riwayat menyimpan dua sudut terakhir untuk tiap pembicara. Peluang ekspresi pasien mengatur akting. Kamera tetap terkunci selama ucapan. Pilih Uji kamera untuk menguji posisi statis. |
| Dialog | Batas kata, karakter dan baris dokter, kecepatan teks, baris dan panjang komentar pasien serta durasi suara pasien. |
| Cerita | Cepat, Seimbang, Hiburan atau Kustom. Mode Kustom membuka durasi tindakan biasa dan spesial. Masing-masing varian memiliki batas sendiri. Pengaturan ini mengubah tindakan visual. Fase bicara menunggu pemutar suara selesai. |
| Suara | Suara dokter dan pasien, volume efek, suasana, musik, redaman, pilihan musik, impor dan pratinjau efek. |

### Komentar dan privasi

1. Periksa teks lengkap hingga 1.500 titik kode Unicode. Teks yang melanggar batas masukan ditolak. Keluhan serius yang dikenali melewati jalur aman tanpa penanganan komedi, lelucon potongan atau stempel.
2. Simpan sumber terpisah di SQLite. Teks sumber hanya diperlukan oleh pengelola dan untuk perhitungan ulang. Penghapusan identitas dan komentar berjalan setiap menit untuk riwayat yang sudah berakhir lebih dari tujuh hari. Salinan cadangan yang dibuat admin terpisah dari pembersihan ini.
3. Ukur baris dari lebar glif Nunito 820 ukuran 28 pada kanvas 720 × 1280. Tabel bawaan dihasilkan oleh Godot. Ada cadangan ruang untuk kerning dan ukuran konservatif untuk glif di luar tabel. Karakter gabungan dipotong dengan `Intl.Segmenter`. Ketersediaan bentuk emoji tetap bergantung pada fon renderer.
4. Default baru memakai 150 grafem termasuk elipsis, empat baris dan 16 detik. Dengan pemotongan mati, teks yang melampaui ruang ditolak. Sintesis pasien dapat diulang paling banyak tiga kali dengan teks lebih pendek bila suara terlalu panjang. Jika masih melampaui batas, gunakan subtitel pasien tanpa memutar klip terpotong.
5. AI menerima teks terakhir yang ditampilkan. Metadata `displayedComment`, `isTruncated`, `truncationReason` dan `patientLines` berada pada paket. Alasan pemotongan dapat berupa `character_limit`, `bubble_limit` atau `audio_limit`. Nama lama `originalComment` di paket Godot hanya memuat teks tampilan. Dokter mempunyai satu balon per giliran. Server menyiapkan baris tetap dalam `doctorLines` sebelum sintesis. Teks yang sama dipakai untuk subtitle dan suara.
6. Pengaturan yang memengaruhi isi dialog memicu persiapan ulang entri tertunda. Perubahan kamera, warna, tempo visual dan mixer dapat menggunakan kembali audio READY. Episode yang sudah tampil menuntaskan dialognya.

### Dialog dan kamera

- Sudut pasien menampilkan kursi dan orang yang menunggu di belakangnya. Sudut dokter memperlihatkan berkas, pena, tangan dan telepon. Bingkai terdekat tetap menyisakan ruang untuk bahu dan tangan. Monitor hanya tampak dari samping saat menguji akting. Botol muncul ketika digunakan.
- Gerak mulut memakai amplitudo WAV dan perkiraan bunyi vokal dari posisi dalam kata. Ketukan tangan, bahu dan alis menekankan ucapan. Pemilih adegan mengutamakan kecocokan keluhan di antara variasi yang sudah lolos aturan hasil, gift, jeda penggunaan dan peluang kelangkaan.
- Di tab Dialog, batas awal dokter adalah 130 karakter, 18 kata dan 4 baris. Rentang pengaturan masing-masing 85–150 karakter, 10–25 kata dan 3–4 baris. Batas kata adalah maksimum. Reaksi lebih pendek tetap sah. Lebar setiap baris mengikuti tabel Nunito 820 pada 28 piksel, dengan anggaran 541 piksel dari 552 piksel yang tersedia.
- Jawaban yang terlalu panjang memicu satu permintaan ulang, maksimal 65 karakter dan 9 kata, dalam tenggat awal. Respons yang tetap gagal diperiksa diganti dengan reaksi lokal sebelum suara dokter dibuat. Pengaturan lama yang melewati rentang baru kembali ke nilai awal. Prompt kustom tetap disimpan.
- Di awal giliran, Godot memilih satu sudut untuk pembicara. Gestur tidak dapat memindahkan kamera. Pemutar menunggu sinyal `finished` lalu mempertahankan balon sekitar 0,14 detik untuk pasien atau 0,26 detik untuk dokter. Jika klip tidak tersedia, game memakai durasi baca. Penjaga waktu tidak menghentikan suara yang masih diputar.
- Penyedia saat ini memberikan WAV dan durasi. Estimasi kemunculan kata dokter memakai posisi pemutaran, panjang kata dan tanda baca. Teks awal selalu terlihat dan posisi baris tidak bergerak.
- Urutan biasa adalah pasien → dokter → hasil → cutscene. Pada `DIRECTOR_CALL`, setelah keluhan terdengar dering. Dokter mengangkat gagang dan menjawab direktur dengan satu kalimat yang disiapkan secara lokal. Ia menutup telepon sebelum menghadap pasien untuk tanggapan berikutnya. Paket READY juga menyimpan suara, sudut dan baris percakapan telepon. Pada `VIP_CALL`, lift baru terbuka setelah hasil tampil.

### Kartu pasien

Ollama memilih `variant` dan `action` serta membuat `dialogue` dan `diagnosisLabel` dalam satu respons dari keluhan yang sudah melalui moderasi dan pemotongan. Diagnosis berupa julukan komedi fiktif sepanjang 2–6 kata, maksimal 32 karakter. Hanya dialog yang masuk ke balon dan sintesis suara. Hasil permainan tetap ditentukan server.

Server memeriksa format, pasangan tindakan dan varian, kesesuaian status, filter topik, panjang teks, isi kartu dan tanda pergantian topik yang jelas. Bila respons ditolak, model mendapat satu kesempatan memperbaiki seluruh JSON. Saat siaran, kegagalan berulang pada pasien biasa memicu adegan umum dengan respons lokal berlabel MockAI. Pemeriksaan ini tidak bisa menjamin model selalu paham maksud penonton.

Di **Provider AI → Uji provider**, pilih **Status untuk tes** dan klik **Jalankan tes**. Panel menampilkan provider, keluhan yang diproses, adegan, dialog dan diagnosis atau melaporkan kegagalan provider. Tes memakai daftar adegan aktif tanpa riwayat siaran. Saat mode MockAI aktif, contoh saldo tinggal lima ribu menghasilkan “Krisis uang stadium akhir”. Ollama bisa menulis lelucon yang berbeda.

Setelah jawaban dokter, kamera kembali ke pasien. Kartu menampilkan foto profil yang sudah tersedia, nama akun dan nomor pasien. Jika foto kosong, Godot mengambil satu potret dari adegan 3D dan melepasnya saat kartu hilang. Bila gambar tidak tersedia, kartu menggunakan inisial. Nama yang sangat panjang disingkat di tengah agar empat karakter terakhir tetap terbaca.

| Hasil dari server | Status pada kartu | Stempel |
| --- | --- | --- |
| `SEMBUH` | Boleh pulang | Hijau, SEMBUH |
| `RAWAT_INAP` | Belum sembuh | Jingga, RAWAT INAP |
| `DIRUJUK` | Belum sembuh | Merah, DIRUJUK |

Nama dan diagnosis muncul lebih dahulu. Server membagi diagnosis menjadi satu atau dua baris utuh. Status, cap miring dan bunyi ketukan muncul bersamaan setelah 0,66–1,02 detik, mengikuti jumlah kata. Pengaturan **Tahan stempel** menentukan berapa lama hasil tetap terlihat setelah cap mendarat, antara 0,5 dan 1,5 detik. Penghitung di atas layar tetap mengikuti episode yang telah selesai. Jalur aman melewati kartu dan bunyi stempel.

### Gerak dan rekaman

Godot dan FFmpeg menargetkan 30 fps di profil LOW, BALANCED dan HIGH. Pilih ULTRA_LOW untuk 15 fps. Saat pengaturan lama menunjukkan 25 fps pada kedua kolom, pembaruan pertama mengubah keduanya ke 30. Pilihan manual berikutnya tetap tersimpan.

- **Reaksi cap** di [verdict.gd](../game/animations/verdict.gd) dimulai tepat pada `stampAt`. Waktu untuk membaca diagnosis dan waktu tampilan hasil mengikuti pengaturan server. Pada mode aman, kartu, efek cap, dan reaksi lelucon tidak tampil. Pratinjau cerita di Studio sekarang dimulai di kursi konsultasi sebelum tindakan.
- **Interaksi** mengikuti arah pandang dan pergerakan benda. Dr. Bimo memegang berkas ketika menjawab direktur. Di luar gedung, pasien membawa payung sambil berjalan pergi. Di VIP, tunggu sampai kipas menerbangkan mahkota atau formulir. Dengan dua karakter, suster yang sama mengantar kursi lalu pindah untuk mengipasi pasien.
- **Render lewat CPU di Windows** memakai kanvas 576 × 1024 bila ANGLE melaporkan Microsoft Basic Render Driver dan lebar adegan 3D paling besar 360 piksel. Ini mengurangi piksel yang disalin sebelum kompresi JPEG. Pada perangkat lain kanvas tetap 720 × 1280. Resolusi keluaran mengikuti pengaturan encoder.
- **Monitor** memakai koneksi admin yang sudah terautentikasi. Membuka pratinjau mengaktifkan aliran JPEG. Beralih ke tab tersembunyi menghentikannya. Gambar dapat dilewati jika monitor lambat. Audio game tetap diputar di Godot.
- **Rekaman** mengikuti jumlah sampel stereo dari game. Godot memproses sampai tiga gambar sekaligus. Server mengurutkan gambar dan memberi waktu hingga sekitar 100 ms untuk menunggu gambar saat audio datang berkelompok. Saat sumber melambat, encoder dapat mengulang gambar untuk menjaga sinkronisasi. Profil demo mencatat `outputFps`, `repeatedFrames`, `skippedFrames` dan statistik render.
- **Obat** memiliki sudut serah terima dari kedua arah. Setelah botol diterima, kamera mengikuti pasien. Nonaktifkan kamera dinamis untuk menggunakan pengambilan tetap di meja. Kamera saat dokter dan pasien berbicara tetap terkunci.
- **Rujukan ambulans** memakai lima sudut untuk memperlihatkan suster menjemput pasien, mengangkatnya, memasukkannya lewat pintu belakang, menangkap sepatu dan berlari mengejar mobil. Matikan kamera dinamis untuk melihat seluruh aksi dari satu posisi. Pada varian mini, kendaraan membesar saat pintu terbuka. Ukuran pasien tetap.
- **Dialog tambahan** ada di [scene_lines.gd](../game/animations/scene_lines.gd). Penentuan waktu memakai proporsi durasi adegan. Balon menampilkan nama pasien atau Suster dan menggerakkan mulut tanpa panggilan AI atau TTS tambahan. Di VIP, suster kedua mengipasi pasien. Pada batas dua karakter, suster pendorong berpindah ke sisi kursi.
- **Uji visual** menambahkan opsi `--polish` setelah `--showcase --gallery` untuk memeriksa 12 varian. Tambahkan `--pair` untuk memeriksa kedua adegan VIP dengan satu suster. Pakai folder `RS_DATA` khusus uji dan Godot Compatibility dengan `opengl3_angle` di Windows.
- **Uji ambulans** memakai `--showcase --gallery --transport` untuk menangkap 27 gambar per varian di `RS_DATA/gallery`. Periksa kedua tangan saat mengangkat, kaki pasien saat melewati pintu, posisi sepatu di tangan dan wajah suster saat mengejar. Baris terakhir yang diharapkan memuat `RS_VERIFY 2 errors=0`.
- **Uji interaksi** memakai `--showcase --gallery --reaction` untuk hujan, telepon, obat, rontgen dan ranjang. Gunakan `--showcase --gallery --fan` untuk VIP dan tambahkan `--pair` untuk satu suster. Opsi `--software-canvas` menguji kanvas yang dipakai pada renderer perangkat lunak Windows. Periksa `errors=0` di akhir log setiap pengujian.

### Audio

Dua komposisi instrumental orisinal memakai sintesis periodik 16 birama, pola bas, petikan, pukulan bilah, kunci lembut dan perkusi ringan. **Poli Pagi** berjalan pada 96 BPM selama 40 detik. **Jaga Sore** berjalan pada 90 BPM selama 42,67 detik. Berkas `.score` adalah Ogg Vorbis stereo 24 kHz. Untuk membuat ulang gunakan `node scripts/score.ts` dengan FFmpeg tersedia.

Pemutar berada pada node utama Godot, di luar tujuh lokasi. Perubahan trek atau mode loop memuat ulang pemutar. Mode tanpa jeda memakai loop internal audio. Jika dimatikan, trek diputar lagi melalui sinyal selesai. Mute menangguhkan trek. Gain awal untuk instalasi baru adalah 100% per suara, 22% musik, 74% efek, 8% suasana. Saat karakter berbicara, redaman 38% mempertahankan 62% level musik dan suasana. Pengaturan lama yang masih sama dengan nilai awal turut diperbarui satu kali. Mute dan level khusus dipertahankan. Serangan dan pelepasan memakai interpolasi eksponensial. Master memasang limiter sebelum perekaman. Sebanyak 21 efek bisa diuji dari dashboard. Ketukan stempel memakai dua lapisan bunyi. Hujan diiringi empat nada trombon menurun, lalu rengekan. Ayunan kipas dan lompatan menuju ambulans juga memicu efek.

Impor menerima berkas yang dapat dibaca browser hingga 32 MB, durasi 1–120 detik. Gunakan musik yang sudah diizinkan pemiliknya untuk siaran. Pemilih berkas mengganti satu slot lokal. Browser mengirim PCM mono 24 kHz melalui endpoint admin. Server membatasi ukuran, menghaluskan tepi 10 ms dan menyimpan WAV di direktori data. Untuk hasil mulus, potong materi pada ketukan yang cocok sebelum mengimpor. Aplikasi tidak mengatur tempo atau menyambungkan frasa yang berbeda secara otomatis.

### Menjalankan ulang pemeriksaan

Jalankan dari root proyek setelah penyiapan biasa. Contoh PowerShell berikut menggunakan folder simulasi tersendiri. Pada Windows, profil proses memerlukan PowerShell 7. Fungsi perekaman mengosongkan kredensial untuk proses uji dan menggunakan suara mock bahasa Indonesia. Urutan cerita hanya dipilih oleh skrip pengujian dan tetap melewati validasi kesesuaian hasil permainan.

```powershell
$env:RS_DATA = Join-Path (Resolve-Path data) "integration-art"
npm.cmd test
npm.cmd run build
node scripts/cinematic-demo.ts --hotfix
```

Setiap rekaman mencetak lokasi `data/integration-cinema-...` sendiri. Untuk menambahkan bab MP4 dan merangkum metrik gunakan folder yang sesuai sebagai argumen kedua.

```powershell
node scripts/phase3-report.ts data/integration-cinema-XXXXX data/konsultasi hotfix --consultation
```

Uji `--hotfix` merekam enam konsultasi biasa dan satu panggilan VIP berlabel MockAI dan MockTTS. Uji memeriksa urutan fase, tiga rig siap pakai, seluruh sinyal akhir audio dan 15 giliran. Pada setiap frame saat berbicara, pemeriksaan di Godot mencakup posisi dan sudut pandang kamera, jumlah pergantian, keberadaan balon, susunan baris, kemunculan kata, posisi antrean dan ukuran wajah. Profil mencatat lebar proyeksi wajah tanpa rambut relatif terhadap lebar frame dalam `framing`. Penambahan bab memakai salinan stream asli pada kecepatan normal.

Untuk meregenerasi tabel fon jalankan Godot dengan `--headless --path game --script res://scripts/measure_font.gd`. Pemeriksaan gambar di Windows memakai Compatibility dan `--rendering-driver opengl3_angle` pada jendela Godot dengan argumen proyek `-- --showcase --gallery`. Opsi `--seats` memeriksa avatar dan `--acting-test` memeriksa pose. Opsi `--showcase` sendiri menangkap susunan kamera.

### Memeriksa kartu

[Lihat tiga contoh diagnosis dan cap](preview/phase4/diagnosis.jpg) dan [reaksi setelah cap](preview/phase4/ekspresi.jpg). Dari root proyek, jalankan uji grafis berikut untuk tiga hasil, variasi ekspresi, nama panjang, foto yang tersedia dan jalur aman. Sepuluh kasus menghasilkan `RS_CARDS_PASS 10`. Gambar di `shots` dengan akhiran `-HIT` memperlihatkan saat cap turun dan `-REACT` memperlihatkan reaksi lanjutannya.

```powershell
$env:RS_DATA = (New-Item -ItemType Directory -Path data/integration-cards -Force).FullName
.\tools\Godot_v4.8-stable_win64_console.exe --path game --rendering-method gl_compatibility --rendering-driver opengl3_angle --audio-driver Dummy --script res://scripts/check_cards.gd
```

Untuk demo, tiga pasien pertama memperlihatkan masing-masing hasil. Pemutar memeriksa satu bunyi stempel di antara hasil dan tindakan setiap pasien. Ganti `XXXXX` dengan akhiran folder yang tercetak saat merekam.

```powershell
node scripts/cinematic-demo.ts --cards
node scripts/phase3-report.ts data/integration-cinema-XXXXX data/kartu-pasien cards
```

### Dua kejutan suster dan scan dompet

Di panel **Pratinjau adegan**, pilih tindakan dan varian akhir berikut. Untuk memasukkan pasien demo ke awal antrean, gunakan tombol tindakan di bagian uji adegan. Pengaturan Seimbang dengan kecepatan normal memberi waktu untuk membaca balon. Mode Kustom dan batas per varian bisa mempersingkat dialog.

| Tindakan | Varian akhir | Durasi seimbang | Gerakan yang perlu diperiksa |
| --- | --- | ---: | --- |
| Tablet raksasa | Tablet rasa kasur | 9,85 dtk | Suster menggelindingkan tablet. Pasien melompat dan tertidur di atasnya. |
| Suntikan jumbo | Lomba lari dadakan | 9,25 dtk | Pasien lari sambil menangis. Suster mencentang daftar, lalu pasien mengintip dari balik pintu. |
| Rontgen absurd | Dompet transparan | 12,85 dtk | Dokter mengarahkan pasien ke radiologi. Saldo berubah menjadi nol. Suster mengangkat struk, lalu pasien menangis. |

Ketiga varian mendukung ketiga hasil pemeriksaan. Untuk mencoba scan dompet dari antrean, gunakan keluhan seperti “Dok, saldo saya tinggal lima ribu”. Pemilih adegan tetap mempertimbangkan aturan katalog. Saat pembaruan, daftar tindakan yang sebelumnya lengkap mendapat Tablet raksasa secara otomatis. Jika beberapa tindakan sengaja dinonaktifkan, centang Tablet raksasa di pengaturan untuk menambahkannya.

Galeri `--showcase --gallery --jumbo` menguji 21 titik waktu per varian dengan Godot Compatibility dan ANGLE. Gunakan direktori `RS_DATA` terpisah. Pada akhir log, periksa `RS_VERIFY 3 errors=0`. Untuk memeriksa seluruh 25 varian, hilangkan `--jumbo`.

Rekam [sembilan episode simulasi](benchmarks/ekspresi.json) dengan urutan obat, ranjang, ambulans, dompet, tablet, suntikan, hujan, badut dan panggilan VIP. Setiap bab mencakup konsultasi dan stempel. Ganti `XXXXX` dengan akhiran folder rekaman.

```powershell
node scripts/cinematic-demo.ts --comedy
node scripts/phase3-report.ts data/integration-cinema-XXXXX data/ekspresi comedy
```

### Pemilihan adegan oleh Ollama

Saat episode disiapkan, backend menetapkan status dan menandai pilihan yang tertutup pada katalog 25 varian. Aturannya mencakup status, lokasi, tindakan aktif, bobot nol, jeda serta pencegahan pengulangan. Tag keluhan dipakai untuk memeriksa topik yang dinilai model. [Panduan pemilihan](../backend/src/ai/selection.ts) menjelaskan syarat cerita dan arah dialog tiap pilihan yang tersedia. Ollama dan provider kompatibel OpenAI membaca keluhan yang tampil, termasuk bahasa gaul dan penyangkalan. Keduanya dapat memilih varian tanpa kecocokan kata kunci. Gift dan tindakan manual tetap membatasi pilihan saat tersedia. Keluhan berisiko yang dikenali melewati proses ini.

Contoh respons untuk “Dok, tiap Senin saldo saya habis buat bayar kos” dengan status RAWAT_INAP bila scan dompet tersedia.

```json
{
  "topic": "money",
  "variant": "WALLET",
  "action": "XRAY",
  "emotion": "amused",
  "dialogue": "Wah, kosnya doyan duit. Yuk, kita rontgen dompetmu.",
  "diagnosisLabel": "Kos pemakan saldo"
}
```

Jika keluhan kurang jelas atau tidak punya adegan khusus yang cocok, model mengisi `variant` dan `action` dengan `GENERAL` sambil tetap membuat dialog dan diagnosis berdasarkan keluhan. Server memakai vitamin untuk SEMBUH, ranjang biasa untuk RAWAT_INAP atau ambulans biasa untuk DIRUJUK. Jika pilihan utama tidak tersedia, dokter bisa menepuk jidat. Bila semua adegan umum terhalang, episode selesai di ruang konsultasi. Saat pasien maju ke depan antrean, server memeriksa ulang aturan pemutaran. Jika adegan sudah tidak tersedia, server meminta ulang satu paket cerita dengan status pasien yang sama.

MockAI untuk simulasi offline masih memakai pola teks. Pratinjau di Studio dan video demo lengkap menampilkan contoh terpilih dari katalog.

Pada pemilihan oleh AI, bobot dan preferensi adegan langka 17% menjadi petunjuk saat beberapa pilihan sama cocok. Persentase ini tidak menjamin frekuensi tayang. Mode simulasi MockAI memakai undian. Enam varian masuk kelompok langka. Kepala jumbo bisa mengikuti ketiga hasil konsultasi dan memiliki jeda 60 detik setelah dipakai. Jika peluang langka diatur ke nol, seluruh kelompok itu dikeluarkan dari pilihan.

### Demo lengkap 25 episode

[Cuplikan 25 cerita](preview/phase4/cerita.jpg) · [Profil dan waktu tiap bab](benchmarks/cerita.json) · [Perpindahan ke radiologi](preview/phase4/alur.jpg)

Pilih tindakan dan varian di **Studio sinematik → Pratinjau adegan**. Panel di bawah pilihan avatar memperlihatkan contoh keluhan, telepon bila ada, ucapan dr. Bimo dan diagnosis di kartu. Demo lengkap dan pratinjau mengambil contoh dari [katalog yang sama](../game/assets/stories.json). Saat live, Ollama memilih adegan dan menulis jawaban serta diagnosis dari komentar yang tampil. Kalimat singkat selama aksi mengikuti gerak karakter di [scene_lines.gd](../game/animations/scene_lines.gd).

Untuk memutar kepala besar tanpa menunggu undian, buka **Studio sinematik → Pratinjau adegan**. Pilih tindakan **Kepala balon** dan varian **Kepala jumbo**, lalu klik **Putar adegan**. Saat live, komentar seperti “Dok, habis dipuji kok topi saya jadi sempit?” membantu pemilih mencocokkan topik.

| Bab | Keluhan contoh | Adegan |
| --- | --- | --- |
| 1. Kepala jumbo | “Dok, tiap dipuji, topi saya langsung sempit.” | Suster memuji pasien di depan cermin. Kepalanya membesar hingga ia kesulitan melewati pintu. |
| 2. Riwayat tanpa ujung | “Dok, catatan keluhan saya udah siap.” | Pasien menyodorkan kertas. Dokter baru tahu panjangnya saat membuka lipatan. |
| 3. Ayam nyasar | “Dok, tiap lapar perut saya bunyinya kayak ayam.” | Suster membantu mencari sumber bunyi di layar. |
| 4. Dompet transparan | “Dok, saldo saya tinggal lima ribu.” | Suster menunjukkan biaya cek saldo. |
| 5. Jempol kompetitif | “Dok, habis mabar jempol saya gerak sendiri.” | Pasien protes saat suster menawarkan untuk menghapus game. |
| 6. Sinyal mantan | “Dok, mantan saya muncul terus di mimpi.” | Pasien menanyakan cara merekatkan hati yang retak. |
| 7. Vitamin ceria | “Dok, senyum saya hilang tiap lihat kalender. Gajian masih dua minggu lagi.” | Bimo menyerahkan vitamin. Pasien mencicil senyum pertamanya sebagai uang muka. |
| 8. Lomba lari dadakan | “Dok, saya kalau dengar alarm malah tidur lagi.” | Pasien langsung melek dan lari saat melihat jarum raksasa. Ternyata itu pulpen absen. |
| 9. Panggilan VIP | “Dok, saya disuruh langsung masuk sama om saya. Katanya udah kenal dokter.” | Pasien minta dikipasi atas nama omnya. Mahkotanya malah terbang ke kepala suster. |
| 10. Payung berdua | “Dok, saya sampai pindah kota biar bisa lupa sama mantan.” | Pasien sudah pindah kota, tetapi awan hujan mengekor sampai ikut berteduh di bawah payung. |
| 11. Ranjang tanpa rem | “Dok, saya alergi sama hari Senin. Baru dengar alarm saja rasanya pengin kabur sambil tiduran.” | Pasien minta melewati hari Senin. Ranjangnya meluncur begitu cepat sampai ia merasa sudah Selasa. |
| 12. Rujukan kilat | “Dok, saya lupa jalan pulang habis lembur. Di peta alamat rumah saya kok masih kantor?” | Suster memastikan pasien diantar ke RS sebelah. Satu sepatu tertinggal dan masih harus lembur. |
| 13. Lulusan sirkus | “Dok, kucing saya lebih terkenal dari saya.” | Tirai terbuka. Pasien yang ingin menyaingi popularitas kucingnya kini tampil sebagai badut. |
| 14. Jidat lembur | “Dok, saya lupa mau mengeluh apa.” | Bimo ikut lupa dan menepuk jidat. Pasien malah bertanya mereka tadi membahas apa. |
| 15. Tamu kehormatan | “Dok, saya kecanduan gratis ongkir.” | Pasien minta kipas gratis. Kipas mengirim mahkota ke kepala suster. Pasien protes karena salah kirim. |
| 16. Cuti mendadak | “Dok, bantal saya minta cuti.” | Pasien membahas cuti bantalnya. Bimo malah memasang papan cuti dan meninggalkan meja. |
| 17. Pose juara | “Dok, saya juara lomba bangun siang.” | Pasien mengangkat botol vitamin seperti piala dan baru sadar pialanya punya tutup. |
| 18. Telepon direktur | “Dok, tiap buka kulkas isinya cuma angin.” | Direktur tahu isi kulkas tanpa ditanya. Setelah menutup telepon, Bimo menyampaikan permintaan maafnya. |
| 19. Hujan lokal | “Dok, tiap galau rambut saya basah.” | Cuaca di halaman cerah. Hanya kepala pasien yang diikuti hujan. |
| 20. Ekspres rebahan | “Dok, saya ngantuk habis olahraga.” | Pasien hampir tertidur. Begitu ranjang melaju, kantuknya hilang. |
| 21. Hujan formulir | “Dok, struk belanja saya sepanjang karpet.” | Suster memegang struk sambil mengipas. Struk menempel di wajah rekannya yang kini diminta membayar. |
| 22. Shift tidur | “Dok, saya mau tidur lima menit lagi.” | Pasien tidur di kamar rawat. Dalam tidurnya, ia menawar agar lima menitnya baru dimulai besok. |
| 23. Ambulans mini | “Dok, saya pesan jemputan paling hemat.” | Jemputan hematnya mungil. Pasien muat, tetapi sepatu yang tertinggal kena ongkos bagasi. |
| 24. Dokter pengganti | “Dok, boleh gantian saya yang periksa?” | Pasien tiba-tiba duduk di kursi dokter dan memakai kacamata. Padahal ia cuma bercanda. |
| 25. Tablet rasa kasur | “Dok, tiap mau olahraga malah rebahan. Ada yang praktis?” | Pasien mencoba peregangan di atas tablet raksasa dan malah tertidur. |

Ollama menerima petunjuk tentang situasi yang cocok untuk kepala jumbo, catatan panjang, rontgen ayam dan adegan lainnya. Bab rontgen berawal di ruang konsultasi sesudah stempel. Dokter menunjuk jalan keluar, pasien berjalan dan pintu radiologi menutupi perpindahan lokasi. Suster menyambut pasien sebelum alat memindai. Dialog tambahan diatur di [scene_lines.gd](../game/animations/scene_lines.gd) sesuai gerak karakter. Mode kamera tetap juga mengikuti pergantian ruangan.

Pakai `--showcase --gallery --alur` untuk memeriksa 18 titik waktu pada setiap bab revisi. Setelah `RS_VERIFY 6 errors=0`, hilangkan `--alur` untuk menguji seluruh 25 varian. Katalog aktif tidak lagi memuat joget di halaman dan UFO. Saat basis data lama dibuka, paket antrean yang perlu diganti disiapkan ulang dengan hasil konsultasi yang sama.

Perintah berikut memakai basis data simulasi terpisah. Jalankan dari root proyek dan ganti `XXXXX` dengan akhiran folder yang dicetak perekam.

```powershell
node scripts/cinematic-demo.ts --full
node scripts/phase3-report.ts data/integration-cinema-XXXXX data/demo-lengkap full
```

File `RS-Sehat-Kagak-Phase4-Lengkap.mp4` memuat satu bab per varian. Bab 1–6 memperlihatkan perubahan alur. Bab 7–25 mencakup semua varian lain. Simulasi mengatur urutan cerita dan memeriksa kelayakan tiap pilihan terhadap hasil server. Frekuensi dalam rekaman ini tidak mewakili frekuensi saat live. Tes terpisah memeriksa pemilihan semua varian dengan pengaturan bawaan, tanpa gift atau perintah tindakan.

### Contoh konsultasi

[Profil dan pemeriksaan kamera](benchmarks/consultation.json) · [Perbandingan bingkai sebelum dan sesudah](preview/phase4/konsultasi.jpg)

### Galeri pengujian

[Studio dengan panel anggur dan meja walnut](preview/phase4/studio.jpg) · [Pose dokter dan antrean](preview/phase4/pose.jpg)

### Perbandingan dua rekaman sebelum hotfix

| | |
| --- | --- |
| ![Antrean dan pasien](preview/phase4/perbandingan-1.jpg) | ![Profil dan ekspresi](preview/phase4/perbandingan-2.jpg) |
| ![Berkas dan dialog](preview/phase4/perbandingan-3.jpg) | ![Radiologi dan koridor](preview/phase4/perbandingan-4.jpg) |
| ![Telepon dan lift](preview/phase4/perbandingan-5.jpg) | ![Tirai dan fasad](preview/phase4/perbandingan-6.jpg) |

Lihat [catatan uji](../DEVELOPMENT_PROGRESS.md) dan [profil demo](benchmarks/phase4.json).
