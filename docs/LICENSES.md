# Aset dan komponen

Ruang, model, properti, ilustrasi avatar dan efek suara prosedural dibuat dalam kode proyek. Tidak ada wajah, suara kloning, karakter dari game lain atau aset berbayar yang disertakan. Data demo adalah contoh sintetis.

- [Nunito](https://github.com/google/fonts/tree/main/ofl/nunito) dipakai oleh Godot dan didistribusikan bersama [SIL Open Font License](../game/assets/OFL.txt).
- Plus Jakarta Sans disediakan paket @fontsource-variable/plus-jakarta-sans dengan SIL OFL. Ikon dashboard dari lucide-react. Lihat LICENSE masing-masing paket. Distribusi hasil build perlu menyertakan atribusi dan ketentuan lisensi yang sesuai.
- [eSpeak NG versi WASM](https://github.com/echogarden-project/espeak-ng-emscripten) menggunakan GPL-3.0. Komponen mock berjalan pada worker Node. Salinan lisensi tersedia di node_modules/@echogarden/espeak-ng-emscripten/COPYING.
- [Godot](https://godotengine.org/license/) memakai lisensi MIT. [FFmpeg](https://ffmpeg.org/legal.html) yang dipakai untuk video memiliki libx264. Build Windows berasal dari [Gyan.dev](https://www.gyan.dev/ffmpeg/builds/). Keduanya diperoleh installer, tidak dibundel dalam arsip sumber.
- Dependensi npm lainnya tercatat di package-lock.json. Rujuk file lisensi masing-masing paket sebelum mendistribusikan ulang runtime atau build.
- Server, bobot dan referensi suara [Laras](https://github.com/Urdemonlord/laras-tts) serta kredensial Ollama tidak disertakan. Hanya gunakan suara yang diizinkan. Adapter TikTok memakai pustaka komunitas dan bukan afiliasi resmi.
