<?php
// Beban latihan buatan sendiri: pola yang lazim di aplikasi PHP kecil (PDO, mysqli, JSON, templat, tanggal, regex, larik).
declare(strict_types=1);
namespace Latihan;

interface Penyimpan { public function cari(int $id): ?Barang; public function semua(string $kata, int $batas): array; }
enum Status: string { case Aktif = 'aktif'; case Arsip = 'arsip'; public function label(): string { return match ($this) { self::Aktif => 'Dijual', self::Arsip => 'Disimpan' }; } }
final class Barang implements \JsonSerializable {
    public function __construct(public readonly int $id, public readonly string $nama, private int $harga, private int $stok, public readonly Status $status) {}
    public function harga(): string { return 'Rp ' . number_format($this->harga, 0, ',', '.'); }
    public function jsonSerialize(): array { return ['id' => $this->id, 'nama' => $this->nama, 'harga' => $this->harga, 'stok' => $this->stok, 'status' => $this->status->value]; }
    public static function dari(array $r): self { return new self((int) $r['id'], $r['nama'], (int) $r['harga'], (int) $r['stok'], Status::from($r['status'])); }
}
abstract class Gudang implements Penyimpan {
    protected array $ingat = [];
    public function __construct(protected \PDO $db) {}
    protected function ambil(string $sql, array $p = []): array { $s = $this->db->prepare($sql); $s->execute($p); return $s->fetchAll(\PDO::FETCH_ASSOC); }
}
final class GudangBarang extends Gudang {
    public function cari(int $id): ?Barang { return $this->ingat[$id] ??= ($r = $this->ambil('SELECT * FROM barang WHERE id = ?', [$id])) ? Barang::dari($r[0]) : null; }
    public function semua(string $kata, int $batas): array { return array_map(Barang::dari(...), $this->ambil('SELECT * FROM barang WHERE nama LIKE :k ORDER BY nama LIMIT ' . $batas, ['k' => "%$kata%"])); }
}
final class Rute {
    private array $daftar = [];
    public function tambah(string $cara, string $pola, callable $f): void { $this->daftar[] = [$cara, '#^' . preg_replace('#\{(\w+)\}#', '(?<$1>[^/]+)', $pola) . '$#', $f]; }
    public function jalan(string $cara, string $jalur): string {
        foreach ($this->daftar as [$c, $p, $f]) if ($c === $cara && preg_match($p, $jalur, $m)) return $f(array_filter($m, 'is_string', ARRAY_FILTER_USE_KEY));
        http_response_code(404); return 'tidak ada';
    }
}
function e(?string $s): string { return htmlspecialchars($s ?? '', ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8'); }
function lukis(string $judul, callable $isi): string { ob_start(); ?><!doctype html><html lang="id"><head><meta charset="utf-8"><title><?= e($judul) ?></title></head><body><h1><?= e($judul) ?></h1><?php $isi(); ?></body></html><?php return (string) ob_get_clean(); }

$db = new \PDO('mysql:unix_socket=/run/mysqld/mysqld.sock;dbname=latihan;charset=utf8mb4', 'latihan', 'latihan', [\PDO::ATTR_ERRMODE => \PDO::ERRMODE_EXCEPTION, \PDO::ATTR_EMULATE_PREPARES => ($_GET['tiru'] ?? '') === '1', \PDO::ATTR_DEFAULT_FETCH_MODE => \PDO::FETCH_ASSOC]);
if (($_GET['siap'] ?? '') === '1') {
    $db->exec('DROP TABLE IF EXISTS barang, jual, jual_isi; CREATE TABLE barang (id INT PRIMARY KEY AUTO_INCREMENT, nama VARCHAR(120), harga BIGINT, stok INT, status VARCHAR(10), KEY (nama)); CREATE TABLE jual (id INT PRIMARY KEY AUTO_INCREMENT, waktu DATETIME, total BIGINT, KEY (waktu)); CREATE TABLE jual_isi (id INT PRIMARY KEY AUTO_INCREMENT, jual INT, barang INT, jumlah INT, harga BIGINT, KEY (jual), KEY (barang))');
    while ($db->query('SELECT 1')->nextRowset());
}
session_name('latihan'); session_start(['save_path' => sys_get_temp_dir(), 'cookie_httponly' => true, 'use_strict_mode' => true]);
$g = new GudangBarang($db); $r = new Rute();
$r->tambah('GET', '/isi', function () use ($db) {
    $db->beginTransaction(); $s = $db->prepare('INSERT INTO barang (nama, harga, stok, status) VALUES (?, ?, ?, ?)');
    foreach (['Beras', 'Gula', 'Kopi', 'Teh', 'Sabun', 'Minyak', 'Garam', 'Susu'] as $a) for ($i = 1; $i <= 25; $i++) $s->execute([sprintf('%s merek %02d ukuran %d g', $a, $i, $i * 50), 1500 * $i, 40 + $i, $i % 9 ? 'aktif' : 'arsip']);
    $db->commit(); return json_encode(['isi' => (int) $db->query('SELECT COUNT(*) FROM barang')->fetchColumn()]);
});
$r->tambah('GET', '/', fn () => lukis('Daftar barang', function () use ($g) {
    $_SESSION['kunjungan'] = ($_SESSION['kunjungan'] ?? 0) + 1; $semua = $g->semua($_GET['q'] ?? '', 60);
    usort($semua, fn (Barang $a, Barang $b) => $a->status->value <=> $b->status->value ?: strcasecmp($a->nama, $b->nama));
    echo '<table><thead><tr><th>Nama</th><th>Harga</th><th>Status</th></tr></thead><tbody>';
    foreach ($semua as $b) printf('<tr data-id="%d"><td><a href="/barang/%1$d">%s</a></td><td>%s</td><td>%s</td></tr>', $b->id, e($b->nama), e($b->harga()), e($b->status->label()));
    echo '</tbody></table><p>Kunjungan ke-', $_SESSION['kunjungan'], ', ', date('d/m/Y H:i'), '</p>';
}));
$r->tambah('GET', '/api/barang/{id}', function (array $p) use ($g) { header('Content-Type: application/json'); $b = $g->cari((int) $p['id']); if (!$b) http_response_code(404); return json_encode(['data' => $b, 'waktu' => (new \DateTimeImmutable('now', new \DateTimeZone('Asia/Jakarta')))->format(DATE_ATOM)], JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR); });
$r->tambah('POST', '/api/jual', function () use ($db, $g) {
    header('Content-Type: application/json'); $d = json_decode((string) file_get_contents('php://input'), true, 16, JSON_THROW_ON_ERROR); $total = 0; $baris = [];
    foreach ($d['isi'] ?? [] as $x) { $b = $g->cari((int) ($x['barang'] ?? 0)); $n = filter_var($x['jumlah'] ?? 0, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1, 'max_range' => 999]]); if (!$b || $n === false) { http_response_code(422); return json_encode(['galat' => 'Barang atau jumlah tidak sah']); } $h = $b->jsonSerialize()['harga']; $total += $h * $n; $baris[] = [$b->id, $n, $h]; }
    $db->beginTransaction();
    try {
        $db->prepare('INSERT INTO jual (waktu, total) VALUES (NOW(), ?)')->execute([$total]); $id = (int) $db->lastInsertId(); $s = $db->prepare('INSERT INTO jual_isi (jual, barang, jumlah, harga) VALUES (?, ?, ?, ?)'); $u = $db->prepare('UPDATE barang SET stok = stok - ? WHERE id = ? AND stok >= 0');
        foreach ($baris as [$b, $n, $h]) { $s->execute([$id, $b, $n, $h]); $u->execute([$n, $b]); }
        $db->commit();
    } catch (\Throwable $t) { $db->rollBack(); throw $t; }
    return json_encode(['id' => $id, 'total' => $total, 'kode' => strtoupper(substr(hash('sha256', $id . '|' . $total), 0, 8))]);
});
$r->tambah('GET', '/laporan', function () use ($db) {
    header('Content-Type: application/json'); $hari = [];
    foreach ($db->query('SELECT DATE(j.waktu) AS hari, b.nama, SUM(i.jumlah) AS jumlah, SUM(i.jumlah * i.harga) AS nilai FROM jual j JOIN jual_isi i ON i.jual = j.id JOIN barang b ON b.id = i.barang GROUP BY hari, b.id ORDER BY nilai DESC LIMIT 80') as $x) { $hari[$x['hari']][] = ['nama' => ucwords(mb_strtolower($x['nama'])), 'jumlah' => (int) $x['jumlah'], 'nilai' => (float) $x['nilai']]; }
    foreach ($hari as $k => $v) $hari[$k] = ['baris' => $v, 'nilai' => array_sum(array_column($v, 'nilai')), 'rata' => round(array_sum(array_column($v, 'nilai')) / max(1, count($v)), 2)];
    ksort($hari); return json_encode($hari, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE);
});
$r->tambah('GET', '/teks', function () use ($db) {
    $m = new \mysqli('localhost', 'latihan', 'latihan', 'latihan'); $m->set_charset('utf8mb4'); $t = '';
    $h = $m->query('SELECT id, nama, harga FROM barang ORDER BY RAND() LIMIT 40'); while ($x = $h->fetch_assoc()) $t .= $x['id'] . ';' . $x['nama'] . ';' . $x['harga'] . "\n";
    $s = $m->prepare('SELECT nama FROM barang WHERE harga > ? LIMIT 20'); $n = 9000; $s->bind_param('i', $n); $s->execute(); foreach ($s->get_result() as $x) $t .= str_pad(trim($x['nama']), 40, '.') . "\n"; $m->close();
    $kata = preg_split('/[^\p{L}\p{N}]+/u', $t, -1, PREG_SPLIT_NO_EMPTY); $c = array_count_values(array_map('mb_strtolower', $kata)); arsort($c);
    $t = preg_replace_callback('/\b(\d{4,})\b/', fn ($m) => number_format((int) $m[1], 0, ',', '.'), $t); $x = unserialize(serialize(array_slice($c, 0, 30, true)));
    return nl2br(e($t)) . implode(', ', array_map(fn ($k, $v) => "$k=$v", array_keys($x), $x)) . md5($t) . strlen(gzencode($t)) . ' ' . strtr(base64_encode(random_bytes(12)), '+/', '-_') . date(' l, j F Y', strtotime('+1 week monday'));
});
echo $r->jalan($_SERVER['REQUEST_METHOD'], '/' . trim((string) ($_GET['r'] ?? ''), '/'));
