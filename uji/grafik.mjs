// Membuat grafik di uji/grafik/ dan halaman uji/hasil.md dari angka di uji/angka/. Jalankan: node uji/grafik.mjs
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';

const SINI = new URL('./', import.meta.url), FOLDER = new URL('grafik/', SINI), LEBAR = 410, TEPI = 16, KANAN = LEBAR - TEPI;
const baca = (nama) => JSON.parse(readFileSync(new URL(`angka/${nama}.json`, SINI), 'utf8'));
const { alat: ALAT, catatan: CATATAN, susunan: SUSUNAN, ukuran: UKURAN_MB, mulai_ms: MULAI } = baca('keterangan'), kasir = baca('kasir'), sumber = baca('calon'), ekstensi = baca('ekstensi'), aplikasi = baca('aplikasi');

// ---- angka ----

const tengah = (l) => { const u = l.filter((x) => x != null).sort((a, b) => a - b), n = u.length >> 1; return u.length ? (u.length % 2 ? u[n] : (u[n - 1] + u[n]) / 2) : null; };
// Warna menempel ke mesinnya, di semua grafik.
const LAMA = { nama: 'Paket ZTS', warna: 'w2' }, BARU = { nama: 'azzuraphp-mesin', warna: 'w1' }, HEMAT = { nama: 'Ekstensi seperlunya', warna: 'w3' }, DISTRO = { nama: 'Paket distro', warna: 'w4' };
const SERI = [LAMA, BARU, HEMAT, DISTRO], UTAMA = [LAMA, BARU, HEMAT], PHP = [...new Set(kasir.map((x) => x.php))].sort().reverse(), TAHAP = kasir[0].tahap.map((t) => t.serentak);
const milik = (php, s) => kasir.filter((x) => x.php === php && x.sisi === s.nama);
const pada = (php, s, i, ambil) => tengah(milik(php, s).map((p) => ambil(p.tahap[i])));

// ---- gambar ----

rmSync(FOLDER, { recursive: true, force: true });
mkdirSync(FOLDER);
const GAYA = `<style>
text{font:13px system-ui,-apple-system,"Segoe UI",sans-serif;fill:#191919}
.judul{font-size:14px;font-weight:600}.angka{font-weight:600}.redup{fill:#666;font-size:12px}
.alas{fill:#fff;stroke:#e7e7e7}
.w1{fill:#257de0}.w2{fill:#f47230}.w3{fill:#00b894}.w4{fill:#f2a600}
@media(prefers-color-scheme:dark){text{fill:#efefef}.redup{fill:#9c9c9c}.alas{fill:#0d1117;stroke:#303030}
.w1{fill:#338ced}.w2{fill:#e76624}.w3{fill:#00a888}.w4{fill:#d28e05}}
</style>`;
/** Penulis angka yang jumlah desimalnya sama untuk sekumpulan nilai: makin besar nilainya, makin sedikit desimalnya. */
function penulis(nilai) {
  const l = nilai.filter((v) => v != null), maks = Math.max(...l), n = l.every(Number.isInteger) || maks >= 100 ? 0 : maks >= 10 ? 1 : 2, f = new Intl.NumberFormat('id-ID', { minimumFractionDigits: n, maximumFractionDigits: n });
  return (v) => (v == null ? '–' : f.format(v));
}
const b = (n) => Math.round(n * 10) / 10;
const teks = (x, y, isi, kelas = '', rata = '') => `<text x="${b(x)}" y="${b(y)}"${kelas && ` class="${kelas}"`}${rata && ` text-anchor="${rata}"`}>${isi}</text>`;
const daftar = {};
const kartu = (file, judul, satuan, tinggi, isi) => {
  daftar[file] = judul;
  writeFileSync(new URL(file + '.svg', FOLDER), `<svg xmlns="http://www.w3.org/2000/svg" width="${LEBAR}" height="${b(tinggi)}" viewBox="0 0 ${LEBAR} ${b(tinggi)}" role="img">
<title>${judul}</title>${GAYA}
<rect class="alas" x=".5" y=".5" width="${LEBAR - 1}" height="${b(tinggi - 1)}" rx="8"/>
${teks(TEPI, 28, judul, 'judul')}${teks(KANAN, 28, satuan, 'redup', 'end')}
${isi}
</svg>
`);
};
/** Batang mendatar: siku di garis nol, ujungnya membulat. */
const batang = (x, y, w, h, kelas, ket) => { w = Math.max(w, 1.5); const r = Math.min(4, w / 2, h / 2); return `<path class="${kelas}" d="M${b(x)} ${b(y)}h${b(w - r)}a${b(r)} ${b(r)} 0 0 1 ${b(r)} ${b(r)}v${b(h - 2 * r)}a${b(r)} ${b(r)} 0 0 1 ${b(-r)} ${b(r)}h${b(r - w)}z"><title>${ket}</title></path>`; };
/** Nama tiap warna, sebaris kalau muat. Kalau tidak, dibagi dua kolom. */
function legenda(l) {
  const lebar = l.map((s) => 34 + s.nama.length * 6.3), sebaris = lebar.reduce((a, c) => a + c, 0) <= KANAN - TEPI + 18; let x = TEPI, isi = '';
  for (const [i, s] of l.entries()) {
    const y = sebaris ? 46 : 46 + 19 * (i >> 1); if (!sebaris) x = TEPI + (i % 2) * 160;
    isi += `<circle class="${s.warna}" cx="${b(x + 5)}" cy="${y}" r="5"/>` + teks(x + 16, y + 4, s.nama, 'redup'); x += lebar[i];
  }
  return [isi, sebaris ? 64 : 64 + 19 * ((l.length - 1) >> 1)];
}
/** Batang berkelompok: satu kelompok untuk tiap baris, satu warna untuk tiap mesin. */
function kelompok(file, judul, satuan, baris, l = UTAMA) {
  const semua = baris.flatMap((x) => x[1]), angka = penulis(semua), maks = Math.max(...semua), lebar = KANAN - 48 - TEPI; let [isi, y] = legenda(l);
  for (const [ket, nilai] of baris) {
    isi += teks(TEPI, y + 12, ket); y += 19;
    for (const [i, v] of nilai.entries()) { if (v == null) continue; const w = v / maks * lebar; isi += batang(TEPI, y, w, 10, l[i].warna, `${ket}, ${l[i].nama}: ${angka(v)} ${satuan}`) + teks(TEPI + Math.max(w, 1.5) + 7, y + 9.5, angka(v), 'angka'); y += 14; }
    y += 9;
  }
  kartu(file, judul, satuan, y + 6, isi);
}
/** Satu ukuran untuk banyak baris pendek: namanya di kiri, batangnya di kanan. */
function deretan(file, judul, satuan, baris, kelas = 'w1') {
  const semua = baris.map((x) => x[1]), angka = penulis(semua), maks = Math.max(...semua), kiri = 104, lebar = KANAN - 44 - kiri; let y = 44, isi = '';
  for (const [ket, v] of baris) { const w = v / maks * lebar; isi += teks(TEPI, y + 10, ket) + batang(kiri, y, w, 12, kelas, `${ket}: ${angka(v)} ${satuan}`) + teks(kiri + Math.max(w, 1.5) + 7, y + 10.5, angka(v), 'angka'); y += 20; }
  kartu(file, judul, satuan, y + 6, isi);
}

// ---- isi ----

const UKURAN = [
  ['cpu', 'CPU', 'ms per permintaan', (t) => t.cpu_ms],
  ['ram', 'RAM', 'MB', (t) => t.ram_mb],
  ['laju', 'Permintaan yang dilayani', 'per detik', (t) => t.per_detik],
  ['median', 'Waktu jawab, median', 'ms', (t) => t.p50],
];
for (const php of PHP) for (const [file, judul, satuan, ambil] of UKURAN)
  kelompok(`${file}-${php}`, `${judul}, PHP ${php}`, satuan, TAHAP.map((n, i) => [`${n} kasir serentak`, UTAMA.map((s) => pada(php, s, i, ambil))]));
const CALON = [LAMA, BARU, DISTRO], calon = (k) => PHP.map((php) => [`PHP ${php}`, CALON.map((s) => tengah(sumber.filter((x) => x.php === php && x.sisi === s.nama).map((x) => x[k])))]);
kelompok('calon-cpu', 'CPU, 10 kasir serentak', 'ms per permintaan', calon('cpu_ms'), CALON);
kelompok('calon-ram', 'RAM, 10 kasir serentak', 'MB', calon('ram_mb'), CALON);
const APLIKASI = [...new Set(aplikasi.map((x) => x.aplikasi))], perAplikasi = (k) => APLIKASI.map((a) => [a, [LAMA, BARU].map((s) => tengah(aplikasi.filter((x) => x.aplikasi === a && x.sisi === s.nama).map((x) => x[k])))]);
kelompok('aplikasi-cpu', 'CPU halaman depan', 'ms per permintaan', perAplikasi('cpu_ms'), [LAMA, BARU]);
kelompok('aplikasi-ram', 'RAM, 4 pengunjung bersamaan', 'MB', perAplikasi('ram_mb'), [LAMA, BARU]);
deretan('ekstensi', 'RAM tiap ekstensi, satu proses', 'KB', Object.entries(ekstensi).sort((x, y) => y[1] - x[1]));
kelompok('mulai', 'Memulai satu proses PHP', 'ms', Object.entries(MULAI).map(([php, l]) => [`PHP ${php}`, CALON.map((s) => l[s.nama])]), CALON);
kelompok('ukuran', 'Ukuran, PHP 8.4', 'MB', Object.entries(UKURAN_MB).map(([ket, l]) => [ket, CALON.map((s) => l[s.nama])]), CALON);

// ---- halaman ----

const bulat = (n) => new Intl.NumberFormat('id-ID').format(n), semua = kasir.flatMap((p) => p.tahap);
const gambar = (...l) => `<p>\n${l.map((f) => `<img src="grafik/${f}.svg" alt="${daftar[f]}" width="${LEBAR}">`).join('\n')}\n</p>\n`;
const tabel = (kepala, baris) => `| ${kepala.join(' | ')} |\n|${kepala.map((_, i) => (i ? '---:' : '---')).join('|')}|\n${baris.map((x) => { const angka = penulis(x.filter((v) => typeof v !== 'string')); return `| ${x.map((v) => (typeof v === 'string' ? v : angka(v))).join(' | ')} |`; }).join('\n')}\n`;
const lipat = (...isi) => `<details>\n<summary>Tabel angka</summary>\n\n${isi.join('\n')}\n</details>\n`;
const ada = (php) => SERI.filter((s) => milik(php, s).length), jumlah = (l, f) => l.reduce((n, p) => n + p.tahap.reduce((m, t) => m + f(t), 0), 0);
const perPHP = (php) => lipat(...UKURAN.map(([, judul, satuan, ambil]) => tabel([`${judul} (${satuan}), menurut kasir serentak`, ...TAHAP.map(String)], ada(php).map((s) => [s.nama, ...TAHAP.map((_, i) => pada(php, s, i, ambil))]))),
  tabel(['Semua putaran', 'Putaran', 'Permintaan', 'Gagal', 'Penjualan dijawab', 'Penjualan tercatat'], ada(php).map((s) => { const l = milik(php, s); return [s.nama, l.length, bulat(jumlah(l, (t) => t.n + t.gagal)), jumlah(l, (t) => t.gagal), bulat(l.reduce((n, p) => n + p.jual.dijawab, 0)), bulat(l.reduce((n, p) => n + p.jual.tercatat, 0))]; })));
writeFileSync(new URL('hasil.md', SINI), `# Hasil ukur

${ALAT}. Tiap angka adalah nilai tengah dari beberapa putaran yang dijalankan selang-seling. ${CATATAN}

${tabel(['', ...SERI.map((s) => s.nama)], Object.entries(SUSUNAN).map(([k, l]) => [k, ...SERI.map((s) => l[s.nama] ?? '')])).replaceAll('---:', '---')}
${PHP.map((php) => `## Aplikasi kasir, PHP ${php}\n\n${gambar(...UKURAN.map(([f]) => `${f}-${php}`))}\n${perPHP(php)}`).join('\n')}
## Sumber PHP

CPU dan RAM-nya diukur saat memilih, dengan bangunan pertama dan azzuraphp sebelum 0.2.0 dirilis.

${gambar('calon-cpu', 'calon-ram', 'mulai', 'ukuran')}
${lipat(tabel(['10 kasir serentak', ...CALON.map((s) => s.nama)], [...calon('cpu_ms').map(([k, l]) => [`CPU, ${k} (ms per permintaan)`, ...l]), ...calon('ram_mb').map(([k, l]) => [`RAM, ${k} (MB)`, ...l])]), tabel(['', ...CALON.map((s) => s.nama)], [...Object.entries(MULAI).map(([php, l]) => [`Memulai satu proses, PHP ${php} (ms)`, ...CALON.map((s) => l[s.nama])]), ...Object.entries(UKURAN_MB).map(([k, l]) => [`${k}, PHP 8.4 (MB)`, ...CALON.map((s) => l[s.nama])])]))}
## WordPress dan Laravel

${gambar('aplikasi-cpu', 'aplikasi-ram')}
${lipat(tabel(['Halaman depan', LAMA.nama, BARU.nama], [...perAplikasi('cpu_ms').map(([k, l]) => [`CPU, ${k} (ms per permintaan)`, ...l]), ...perAplikasi('ram_mb').map(([k, l]) => [`RAM, ${k} (MB)`, ...l])]))}
## Ekstensi

${gambar('ekstensi')}
${lipat(tabel(['Ekstensi', 'RAM (KB)'], Object.entries(ekstensi).sort((x, y) => y[1] - x[1])))}
`.replace(/\n{3,}/g, '\n\n').trimEnd() + '\n');
console.log(`${Object.keys(daftar).length} grafik dan hasil.md dibuat dari ${kasir.length} putaran, ${bulat(semua.reduce((n, t) => n + t.n, 0))} permintaan`);
