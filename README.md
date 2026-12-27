# Paperclip

Jurnal trading pribadi berbahasa Indonesia untuk Android dan iOS. Profil, posisi, dan refleksi mingguan disimpan dengan Drift dan SQLite di perangkat. Tidak perlu akun atau koneksi ke server. Paperclip menggunakan logo transparan di dalam aplikasi dan logo berlatar hitam untuk ikon Android dan iOS. Saat aplikasi dibuka dari awal, animasi logo berjalan bersamaan dengan pembukaan database. Opsi Kurangi Gerakan di perangkat menggantinya dengan transisi singkat.

## Memasang di Android

Buka [Actions](https://github.com/elbertdusk/Trading-Journal/actions), pilih proses **Android APK** yang berhasil pada cabang proyek, lalu unduh **paperclip-android**. Ekstrak ZIP dan buka `app-release.apk` di Android. Artefak tersedia selama 30 hari. GitHub meminta pengguna masuk untuk mengunduh artefak.

APK ini untuk pemakaian pribadi. Workflow memakai kunci debug sementara milik runner untuk build release. Kunci dapat berbeda pada build berikutnya. Cadangkan JSON terlebih dahulu sebelum mencopot versi lama karena Android akan menghapus data lokal saat aplikasi dicopot. Gunakan kunci rilis tetap sebelum distribusi produksi.

## Penggunaan

1. Pilih **Terang**, **Gelap**, atau **Sistem** di awal sepuluh langkah onboarding. Pilihan awal mengikuti perangkat. Ubah kapan saja di **Profil → Tampilan**. Foto boleh dilewati. Aturan awal membatasi tiga trade per hari dengan Strict Mode aktif.
2. Tekan **+** untuk posisi baru. Gunakan koma atau titik sebagai pemisah desimal tanpa pemisah ribuan. Pilih instrumen, arah, waktu, harga, metode, rating, dan emosi.
3. Di Home, ketuk cincin untuk mengubah batas harian atau kartu sesi untuk menyesuaikan jam. Ketuk ikon mata untuk menyembunyikan hasil dan detail posisi di Home. Pilihan ini tersimpan di perangkat, khusus untuk Home. Riwayat, kalender, statistik, dan berkas ekspor tetap menampilkan data. Gunakan **Set BE**, **Edit SL/TP**, atau **Tutup trade**. Catatan berjalan dan foto dapat dilihat di detail trade. Geser pengatur perbandingan jika kedua foto tersedia.
4. Ketuk tanggal atau tombol kalender di Home untuk membuka **Kalender**. Warna titik mengikuti Net R dari trade yang ditutup hari itu. Biru menandai entry tanpa hasil atau Net R nol. Pilih tanggal untuk melihat semua trade yang dibuka atau ditutup saat itu.
5. Buka **Riwayat** untuk mencari atau menyaring trade. Di **Statistik**, pilih periode dan satuan grafik. Buka review mingguan untuk menulis refleksi, termasuk untuk minggu sebelumnya.
6. Di **Profil**, kelola jadwal, instrumen, metode, batas, dan pengingat Minggu. Jika izin tidak muncul di Android 13 atau lebih baru, buka Pengaturan → Aplikasi → Paperclip → Notifikasi. Sistem dapat menunda notifikasi untuk menghemat baterai.

Tampilan menggunakan Liquid Glass untuk navigasi, sakelar, dan panel. iOS menggunakan font sistem melalui Cupertino. Android memakai [Inter](https://rsms.me/inter/) yang disertakan untuk penggunaan offline dengan [lisensi SIL OFL](assets/fonts/OFL.txt). Tema dan privasi Home adalah preferensi perangkat dan tidak ikut dalam cadangan jurnal.

## Aturan perhitungan

- WIB adalah pengaturan awal. Pilihan lokal mengikuti perangkat. Sesi disimpan saat trade dicatat. Hari trading dan rentang periode memakai zona yang dipilih. Kartu sesi memakai hari dan jam yang kamu atur, termasuk sesi lintas tengah malam. Sesi tersebut mengikuti hari mulai. Jadwal ini tidak membatasi pencatatan trade.
- Batas dihitung dari semua entry pada tanggal itu, termasuk posisi yang sudah ditutup. Saat Strict Mode aktif, pengguna perlu menunggu 10 detik dan menahan tombol selama 3 detik. Jika nonaktif, kelebihan tetap tercatat sebagai overtrade.
- RR adalah jarak TP dari entry dibagi jarak SL awal dari entry. R memakai selisih harga keluar dan masuk sesuai arah posisi, dibagi jarak SL awal. Mengubah SL tidak mengubah penyebut.
- Hasil keuangan masuk pada tanggal exit. Overtrade masuk pada tanggal entry. Minggu berjalan dari Senin sampai Minggu. BE tidak mengubah penyebut win rate. Jika tidak ada WIN atau LOSS, win rate ditampilkan sebagai tanda pisah.
- USD, IDR, dan poin dihitung terpisah. Nilai PnL diisi manual dengan tanda positif untuk WIN, negatif untuk LOSS, dan nol untuk BE.

## Data dan pengembangan

Ekspor CSV menggunakan waktu UTC. Cadangan JSON versi 1 menyertakan data tiga tabel dan foto JPEG dalam base64. Berkas ekspor tidak dienkripsi. Bagikan hanya ke tujuan tepercaya. Pemulihan mengganti isi jurnal dalam satu transaksi. Foto profil dibatasi hingga 1024 piksel, foto trade 1280 piksel.

Proyek menggunakan Flutter 3.50.4, Dart 3.14.4, JDK 21 (target Java 17), dan Android SDK 37. Untuk iOS gunakan macOS dengan Xcode serta tim penandatanganan yang sesuai. Jalankan perintah berikut dari root proyek.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Workflow [Android APK](.github/workflows/android.yml) menjalankan analisis, tes, dan kompilasi setelah perubahan kode didorong ke GitHub. Workflow [iOS](.github/workflows/ios.yml) mengompilasi aplikasi iPhone di macOS dengan `flutter build ios --release --no-codesign`. Artefak `paperclip-ios-unsigned` memerlukan penandatanganan sebelum pemasangan. Untuk regenerasi ikon gunakan `dart run flutter_launcher_icons`.

Modul `lib/domain.dart` memuat aturan perhitungan. `lib/database.dart` menangani tabel SQLite dan pemulihan. `lib/services.dart` menghubungkan Riverpod, media, notifikasi, dan ekspor. Layar dan komponen berada di berkas Dart lain di `lib/`.
