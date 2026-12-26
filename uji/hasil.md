# Hasil ukur

STB HG680P, Cortex-A53, RAM 2 GB, Armbian Debian 13. Tiap angka adalah nilai tengah dari beberapa putaran yang dijalankan selang-seling. Semuanya dilayani azzuraphp dengan OPcache, versi 0.2.0 kecuali di bagian Sumber PHP. CPU dan RAM-nya belum termasuk MariaDB, dan RAM-nya belum termasuk berkas program yang dipetakan. Beban aplikasi kasir dikirim dari PC, beban WordPress dan Laravel dari STB sendiri. azzuraphp-mesin diukur sesudah alamat programnya dipindah seperti saat dipasang AzzuraPanel. Tanpa itu RAM-nya sekitar 1,8 MB lebih besar.

|  | Paket ZTS | azzuraphp-mesin | Ekstensi seperlunya | Paket distro |
|---|---|---|---|---|
| Sumber | pkg.henderkes.com | bangunan sendiri | bangunan sendiri | Debian 13 dan Ubuntu 24.04 |
| PHP | 8.4.29 dan 8.3.38 | 8.4.29 dan 8.3.38 | 8.4.29 dan 8.3.38 | 8.4.29 dan 8.3.6 |
| ZTS | ya | tidak | tidak | tidak |
| Kompilasi | GCC 16.2 | GCC 14.2, PGO, LTO | GCC 14.2, PGO, LTO | GCC 14.2 dan 13.3 |
| Ekstensi yang dilepas | tidak ada | tidak ada | 17 yang tidak dipakai kasir | tidak ada |

## Aplikasi kasir, PHP 8.4

<p>
<img src="grafik/cpu-8.4.svg" alt="CPU, PHP 8.4" width="410">
<img src="grafik/ram-8.4.svg" alt="RAM, PHP 8.4" width="410">
<img src="grafik/laju-8.4.svg" alt="Permintaan yang dilayani, PHP 8.4" width="410">
<img src="grafik/median-8.4.svg" alt="Waktu jawab, median, PHP 8.4" width="410">
</p>

<details>
<summary>Tabel angka</summary>

| CPU (ms per permintaan), menurut kasir serentak | 1 | 10 | 50 |
|---|---:|---:|---:|
| Paket ZTS | 5,84 | 7,22 | 7,60 |
| azzuraphp-mesin | 4,98 | 6,31 | 6,69 |
| Ekstensi seperlunya | 5,02 | 6,25 | 6,66 |

| RAM (MB), menurut kasir serentak | 1 | 10 | 50 |
|---|---:|---:|---:|
| Paket ZTS | 24,8 | 26,3 | 27,3 |
| azzuraphp-mesin | 19,4 | 20,5 | 21,3 |
| Ekstensi seperlunya | 17,0 | 18,5 | 19,1 |

| Permintaan yang dilayani (per detik), menurut kasir serentak | 1 | 10 | 50 |
|---|---:|---:|---:|
| Paket ZTS | 38 | 119 | 114 |
| azzuraphp-mesin | 40 | 119 | 117 |
| Ekstensi seperlunya | 40 | 121 | 117 |

| Waktu jawab, median (ms), menurut kasir serentak | 1 | 10 | 50 |
|---|---:|---:|---:|
| Paket ZTS | 17 | 72 | 425 |
| azzuraphp-mesin | 16 | 70 | 416 |
| Ekstensi seperlunya | 16 | 69 | 418 |

| Semua putaran | Putaran | Permintaan | Gagal | Penjualan dijawab | Penjualan tercatat |
|---|---:|---:|---:|---:|---:|
| Paket ZTS | 3 | 6.628 | 0 | 969 | 969 |
| azzuraphp-mesin | 3 | 6.635 | 0 | 981 | 981 |
| Ekstensi seperlunya | 3 | 6.692 | 0 | 988 | 988 |

</details>

## Aplikasi kasir, PHP 8.3

<p>
<img src="grafik/cpu-8.3.svg" alt="CPU, PHP 8.3" width="410">
<img src="grafik/ram-8.3.svg" alt="RAM, PHP 8.3" width="410">
<img src="grafik/laju-8.3.svg" alt="Permintaan yang dilayani, PHP 8.3" width="410">
<img src="grafik/median-8.3.svg" alt="Waktu jawab, median, PHP 8.3" width="410">
</p>

<details>
<summary>Tabel angka</summary>

| CPU (ms per permintaan), menurut kasir serentak | 1 | 10 | 50 |
|---|---:|---:|---:|
| Paket ZTS | 5,78 | 7,08 | 7,48 |
| azzuraphp-mesin | 4,95 | 6,21 | 6,60 |
| Ekstensi seperlunya | 4,88 | 6,23 | 6,53 |

| RAM (MB), menurut kasir serentak | 1 | 10 | 50 |
|---|---:|---:|---:|
| Paket ZTS | 22,8 | 25,0 | 25,4 |
| azzuraphp-mesin | 18,7 | 20,1 | 20,9 |
| Ekstensi seperlunya | 16,9 | 18,3 | 18,9 |

| Permintaan yang dilayani (per detik), menurut kasir serentak | 1 | 10 | 50 |
|---|---:|---:|---:|
| Paket ZTS | 38 | 119 | 113 |
| azzuraphp-mesin | 40 | 122 | 116 |
| Ekstensi seperlunya | 40 | 122 | 117 |

| Waktu jawab, median (ms), menurut kasir serentak | 1 | 10 | 50 |
|---|---:|---:|---:|
| Paket ZTS | 17 | 72 | 433 |
| azzuraphp-mesin | 16 | 70 | 418 |
| Ekstensi seperlunya | 16 | 69 | 416 |

| Semua putaran | Putaran | Permintaan | Gagal | Penjualan dijawab | Penjualan tercatat |
|---|---:|---:|---:|---:|---:|
| Paket ZTS | 3 | 6.568 | 0 | 963 | 963 |
| azzuraphp-mesin | 3 | 6.863 | 0 | 1.020 | 1.020 |
| Ekstensi seperlunya | 3 | 6.674 | 0 | 981 | 981 |

</details>

## Sumber PHP

CPU dan RAM-nya diukur saat memilih, dengan bangunan pertama dan azzuraphp sebelum 0.2.0 dirilis.

<p>
<img src="grafik/calon-cpu.svg" alt="CPU, 10 kasir serentak" width="410">
<img src="grafik/calon-ram.svg" alt="RAM, 10 kasir serentak" width="410">
<img src="grafik/mulai.svg" alt="Memulai satu proses PHP" width="410">
<img src="grafik/ukuran.svg" alt="Ukuran, PHP 8.4" width="410">
</p>

<details>
<summary>Tabel angka</summary>

| 10 kasir serentak | Paket ZTS | azzuraphp-mesin | Paket distro |
|---|---:|---:|---:|
| CPU, PHP 8.4 (ms per permintaan) | 7,27 | 6,47 | 7,14 |
| CPU, PHP 8.3 (ms per permintaan) | 7,16 | 6,35 | 7,17 |
| RAM, PHP 8.4 (MB) | 26,9 | 20,7 | 27,1 |
| RAM, PHP 8.3 (MB) | 26,4 | 20,9 | 26,0 |

|  | Paket ZTS | azzuraphp-mesin | Paket distro |
|---|---:|---:|---:|
| Memulai satu proses, PHP 8.4 (ms) | 147 | 64 | 367 |
| Memulai satu proses, PHP 8.3 (ms) | 138 | 60 | 154 |
| Unduhan, PHP 8.4 (MB) | 36,9 | 29,7 | 41,2 |
| Terpasang, PHP 8.4 (MB) | 129 | 77 | 128 |

</details>

## WordPress dan Laravel

<p>
<img src="grafik/aplikasi-cpu.svg" alt="CPU halaman depan" width="410">
<img src="grafik/aplikasi-ram.svg" alt="RAM, 4 pengunjung bersamaan" width="410">
</p>

<details>
<summary>Tabel angka</summary>

| Halaman depan | Paket ZTS | azzuraphp-mesin |
|---|---:|---:|
| CPU, Laravel 13 (ms per permintaan) | 37,0 | 31,7 |
| CPU, WordPress 7.2 (ms per permintaan) | 409 | 361 |
| RAM, Laravel 13 (MB) | 47,3 | 41,6 |
| RAM, WordPress 7.2 (MB) | 77,1 | 71,5 |

</details>

## Ekstensi

<p>
<img src="grafik/ekstensi.svg" alt="RAM tiap ekstensi, satu proses" width="410">
</p>

<details>
<summary>Tabel angka</summary>

| Ekstensi | RAM (KB) |
|---|---:|
| intl | 472 |
| curl | 384 |
| redis | 292 |
| mysqli | 112 |
| soap | 88 |
| pdo | 68 |
| gd | 60 |
| zip | 52 |
| sqlite3 | 32 |
| pdo_mysql | 24 |
| pdo_sqlite | 20 |
| gmp | 20 |
| ftp | 20 |
| bcmath | 12 |
| apcu | 12 |
| msgpack | 8 |
| mysqlnd | 4 |
| gettext | 4 |
| fileinfo | 4 |
| igbinary | 0 |

</details>
