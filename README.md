# CarLyrics

Widget lirik Spotify bersinkron untuk CarPlay (iOS 26), dipasang sendiri (sideload) tanpa
Apple Developer Program berbayar. Proyek pribadi, tidak didistribusikan lewat App Store.

## Status

- [x] **Fase 1 – spike:** widget "Tes Sinkron CarLyrics" untuk menguji App Group, ketepatan waktu timeline, dan tombol widget di CarPlay.
- [x] **Fase 2 – `LyricsCore`:** parser LRC, jadwal baris lirik, pencocok hasil LRCLIB, model respons Spotify (dites di CI).
- [ ] Fase 3 – login Spotify + lagu yang sedang diputar
- [ ] Fase 4 – ambil lirik dari LRCLIB + cache
- [ ] Fase 5 – widget lirik sungguhan
- [ ] Fase 6 – layar app + "mode mobil" (opsional)

Fase 3–6 menunggu hasil uji spike di iPhone (lihat di bawah).

## Cara kerja (rancangan akhir)

Widget bekerja mandiri. Setiap kali dimuat ulang, widget:

1. menanyakan lagu yang sedang diputar ke Spotify (`/me/player/currently-playing`),
2. mengambil lirik bersinkron dari [LRCLIB](https://lrclib.net),
3. menjadwalkan **satu entry timeline per baris lirik** sampai lagu selesai,
4. lalu minta dimuat ulang saat lagu berikutnya mulai.

Jadi cukup satu reload per lagu. Tombol ⟳ di widget dipakai kalau lagu di-skip.

## Pasang di iPhone (dari Windows, tanpa Mac)

1. Di PC, pasang **iTunes** dan **iCloud** versi installer dari apple.com (bukan versi Microsoft Store), lalu **AltServer for Windows** dari [altstore.io](https://altstore.io).
2. Sambungkan iPhone dengan kabel. Klik ikon AltServer di tray, pilih **Install AltStore**, lalu pilih iPhone dan login Apple ID. Sebaiknya pakai Apple ID cadangan.
3. Di iPhone, buka **Pengaturan › Umum › VPN & Manajemen Perangkat** dan percayai profil Apple ID tersebut. Lalu aktifkan **Pengaturan › Privasi & Keamanan › Mode Pengembang** (iPhone akan restart).
4. Di iPhone, unduh `CarLyrics.ipa` dari halaman **Releases** repo ini (tag `latest`). Buka **AltStore › My Apps › +**, lalu pilih file itu.
5. Biarkan AltServer tetap berjalan di PC dan terhubung ke Wi-Fi yang sama dengan iPhone. Dengan begitu AltStore memperpanjang app otomatis sebelum masa berlakunya (7 hari) habis.

## Uji spike (Fase 1)

1. Buka app **CarLyrics**. Bagian *App Group* harus menunjukkan **Terhubung**. Catat ID yang ditampilkan.
2. Tambahkan widget kecil **Tes Sinkron CarLyrics** di Layar Utama. Di app, tekan **Tulis nilai & muat ulang widget**. Widget harus menampilkan "Nilai dari app: #1".
3. Untuk CarPlay, buka **Pengaturan › Umum › CarPlay › [mobil] › Widget** dan tambahkan *Tes Sinkron CarLyrics*. Kalau belum sempat ke mobil, uji di **StandBy**: iPhone dalam keadaan terkunci, di-charge, dan diletakkan miring.
4. Amati apakah "Baris N" berganti tiap ±3 detik, dan apakah waktu **jadwal** cocok dengan **jam** di bawahnya.
5. Tekan **Muat ulang** di widget langsung dari layar CarPlay.
6. Setelah ±1 jam, buka app lalu lihat *Reload timeline widget*. Bagikan log lewat tombol ⇪ di kanan atas.

Laporkan hasil berikut:

| | Pertanyaan |
|---|---|
| a | App Group terhubung? ID apa yang dipakai? |
| b | Widget muncul dan tampil di CarPlay? |
| c | Baris berganti tepat waktu? Berapa selisihnya dengan jam? |
| d | Berapa reload per jam yang dikabulkan iOS? |
| e | Tombol *Muat ulang* berfungsi di layar CarPlay? |

## Pengembangan

Tidak perlu Mac. Setiap push ke `main` menjalankan GitHub Actions di `macos-26` dengan urutan berikut:

1. test `LyricsCore` (`swift test`, coverage minimal 80%),
2. `xcodegen generate` lalu `xcodebuild` tanpa tanda tangan,
3. menanam entitlements App Group dengan `ldid` (`scripts/package-ipa.sh`),
4. merilis `CarLyrics.ipa` sebagai pre-release `latest`.

```
LyricsCore/   Swift Package, logika murni (Foundation saja) + test
Shared/       kode bersama app & widget (App Group, penyimpanan bersama)
App/          app iPhone (layar uji/diagnostik)
Widget/       widget extension (WidgetKit)
Config/       Info.plist & entitlements
project.yml   spesifikasi XcodeGen (proyek .xcodeproj tidak di-commit)
```

Bundle ID dasar `dev.carlyrics.app` dan App Group `group.dev.carlyrics.app`. AltStore bisa menambahkan Team ID ke keduanya. `Shared/AppGroup.swift` mencari ID yang benar saat app berjalan.

## Batasan

- **Apple ID gratis:** app kedaluwarsa tiap 7 hari, maksimal 3 app sideload aktif, dan maksimal 10 App ID per 7 hari (app + widget sudah memakai 2).
- **Spotify Development Mode:** pemilik app wajib Premium dan maksimal 5 pengguna.
- **LRCLIB:** tidak semua lagu punya lirik bersinkron di sana.
- **Keselamatan:** lirik yang bergulir bisa mengalihkan perhatian. Sebaiknya dibaca penumpang atau saat berhenti.
