# azzuraphp-mesin

PHP 8.3, 8.4, 8.5, dan 8.6 untuk Linux arm64, dibuat supaya hemat RAM dan CPU di STB. Dibuat untuk [AzzuraPanel](https://github.com/dypras666/azzurapanel) bersama [azzuraphp](https://github.com/dypras666/azzuraphp).

- Tiap versi cuma satu berkas, berisi `php`, `php-fpm`, OPcache, semua ekstensi, dan semua pustakanya. Dari sistem hanya butuh glibc 2.38 ke atas (Debian 13, Ubuntu 24.04, atau yang lebih baru).
- Tanpa ZTS, dikompilasi dengan PGO dan LTO, dan jadwal perintahnya disetel untuk Cortex-A53. Tetap jalan di semua prosesor arm64.
- Alamat memorinya tetap diacak (PIE), dengan RELRO, pelindung tumpukan, dan FORTIFY. AzzuraPanel sejak v1.0.31 mengacak alamat itu sekali saat memasang, supaya tiap aplikasi lebih hemat 1,8 MB RAM.

Ekstensinya ada di [modul.txt](modul.txt), ditambah `uri` dan `lexbor` di PHP 8.5 ke atas. SQLite-nya dengan FTS3, FTS4, dan RTREE, tanpa FTS5. Ekstensi yang tidak dibutuhkan bisa dilepas tanpa membangun ulang:

```ini
; php.ini
azzura.tanpa=intl,gd,curl
```

Yang bisa dilepas ada di [lepas.txt](lepas.txt). Ekstensi yang membutuhkannya ikut dilepas, misalnya `pdo_mysql` kalau `pdo` dilepas. Nama lain diabaikan.

## Hasil ukur

Aplikasi kasir PHP di STB HG680P, tanpa menghitung MariaDB-nya. Grafik lainnya dan tabel angkanya ada di [uji/hasil.md](uji/hasil.md).

<p>
<img src="uji/grafik/cpu-8.4.svg" alt="CPU, PHP 8.4" width="410">
<img src="uji/grafik/ram-8.4.svg" alt="RAM, PHP 8.4" width="410">
</p>

## Pakai

```sh
tar xzf php-8.4.29-linux-arm64.tar.gz
ln php php-fpm        # program yang sama, yang jalan ditentukan namanya
./php -v
```

`php.ini` dibaca dari folder di `PHPRC`, dari folder programnya, lalu dari `/opt/azzurapanel/php/<seri>`. Ekstensi tambahan berupa `.so` tidak bisa dimuat.

## Bangun sendiri

GitHub Actions membangunnya di prosesor arm64 ([bangun.yml](.github/workflows/bangun.yml)). Di mesin sendiri, pakai Debian 13 arm64, atau Debian 13 amd64 dengan qemu-user, sebagai root:

```sh
sh bangun/siap.sh
sh bangun/pustaka.sh
sh bangun/php.sh 8.4.29 siap && sh bangun/php.sh 8.4.29 catat
sh bangun/latih.sh 8.4.29
sh bangun/php.sh 8.4.29 jadi && sh bangun/susun.sh 8.4.29
sh bangun/uji.sh 8.4.29 && sh bangun/bawaan.sh 8.4.29
```

Hasilnya di `hasil/`. Semua kode yang ikut di dalamnya dicocokkan dengan sidik jari di [sumber.txt](sumber.txt), kecuali pustaka Debian yang tanda tangannya diperiksa `apt`. Laravel untuk latihan PGO tidak dipatok versinya, jadi dijalankan sebagai pengguna biasa. `latih.sh` berhenti kalau pengguna itu bisa mengubah kode sumber atau alat bangunnya. `uji.sh` memakai setiap ekstensi sungguhan, dan `bawaan.sh` menjalankan ribuan uji bawaan PHP. Uji bawaan yang boleh gagal ada di [uji/bawaan.txt](uji/bawaan.txt) beserta sebabnya.

Di qemu-user, uji yang memakai JIT sering berhenti karena emulatornya sendiri yang galat (`QEMU internal SIGSEGV`). `uji.sh` cukup diulang, dan `bawaan.sh` melaporkan sekitar 150 kegagalan. Di STB, uji OPcache dan JIT yang sama lulus semua: 971 untuk PHP 8.4 dan 755 untuk PHP 8.3.

## Kapan perlu dibangun ulang

Pustakanya ikut di dalam program, jadi tambalan keamanan baru sampai setelah dibangun ulang. Bangun ulang kalau ada versi baru PHP, atau tambalan keamanan untuk PCRE2, OpenSSL, libxml2, curl, SQLite, ICU, libsodium, atau pustaka gambar. Untuk versi PHP yang sama, cukup buat tag baru dengan tanggal hari itu.

PCRE2 di dalam PHP sering tertinggal dari tambalan keamanannya, jadi tambalan dari [cabang resminya](https://github.com/PCRE2Project/pcre2/blob/main/SUPPORT-LIFECYCLE.md) dipasang lewat `bangun/pcre2-*.patch`. Bangunannya berhenti kalau PHP memakai versi PCRE2 yang belum punya tambalan di sini. igbinary dan msgpack ditambal dari repo resminya supaya bisa dibangun dengan PHP 8.6, karena rilis PECL terakhirnya belum mendukungnya. SQLite 3.55.0 juga ditambal lewat `bangun/sqlite-3.55.0.patch`, dan FTS5-nya baru dinyalakan setelah [lima celahnya](https://security-tracker.debian.org/tracker/source-package/sqlite3) diperbaiki di rilis SQLite.

## Lisensi

Resepnya MIT, kecuali `bangun/pcre2-*.patch` yang memakai [lisensi PCRE2](bangun/lisensi-pcre2.txt), tambalan msgpack di `bangun/msgpack-3.0.1.patch` dan `bangun/tambal.py` yang memakai [lisensi msgpack](bangun/lisensi-msgpack.txt), `bangun/igbinary-3.2.17RC1.patch` yang memakai [lisensi igbinary](bangun/lisensi-igbinary.txt), dan `bangun/sqlite-3.55.0.patch` yang berupa domain publik. PHP, ekstensi, dan pustakanya memakai lisensi masing-masing, dan teks lengkapnya ada di `lisensi.txt` di tiap berkas rilis. PHP, apcu, dan redis dipakai di bawah [PHP License versi 4](bangun/lisensi-php-4.txt), dan Zend Engine di bawah Zend Engine License versi 3. Ini bukan proyek resmi PHP.

This product includes PHP software, freely available from <http://www.php.net/software/>. This software is based in part on the work of the FreeType Team (<https://freetype.org>) and of the Independent JPEG Group.

GMP, libidn2, libunistring, libbcmath, dan libmbfl berlisensi LGPL. Pustaka itu boleh diubah, lalu programnya dibangun ulang dengan resep ini. Kode sumber PHP, termasuk libbcmath dan libmbfl, ada di tiap rilis. Kode sumber paket Debian, termasuk GMP, libidn2, dan libunistring, ada di [snapshot.debian.org](https://snapshot.debian.org/) menurut versi yang tertulis di `isi.txt`.
