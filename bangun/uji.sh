#!/bin/sh
# Menguji hasil susun.sh: setiap modul dipakai sungguhan di terminal, dengan JIT, dan lewat PHP-FPM, lalu setiap ekstensi dicoba dilepas.
# Pakai: sh bangun/uji.sh <versi>
set -e
. "$(dirname "$0")/bersama.sh"
V=$1 S=$(echo ${1%.*} | tr -d .) D=$KERJA/susun-$1 W=$KERJA/uji-$1; U=latih$S P=1${S}50
pengguna $U
rm -rf $W; mkdir -p $W/situs/public $W/tmp; ln -f $D/php $W/php; ln -f $D/php $W/php-fpm; cd $W
cp $UNDUH/$(sumber azzuraphp) azzuraphp; chmod 755 azzuraphp; cp $AKAR/uji/ekstensi.php situs/public/index.php; echo halo > situs/public/halo.txt
tar -xzOf $UNDUH/$(sumber wordpress) --wildcards '*/inter/Inter-VariableFont*.ttf' > huruf.ttf
printf 'openssl.cafile=/etc/ssl/certs/ca-certificates.crt\ncurl.cainfo=/etc/ssl/certs/ca-certificates.crt\nazzura.tanpa=${AZZURA_TANPA}\n' > php.ini
maria; mariadb -e "CREATE DATABASE IF NOT EXISTS uji$S CHARACTER SET utf8mb4; CREATE USER IF NOT EXISTS $U@localhost IDENTIFIED BY '$U'; GRANT ALL ON uji$S.* TO $U@localhost"
chown -R $U tmp situs; chown $U .; J="runuser -u $U -- env HOME=$W TMPDIR=$W/tmp UJI_DB=/run/mysqld/mysqld.sock|$U|$U|uji$S UJI_REDIS=$W/redis.sock UJI_HURUF=$W/huruf.ttf UJI_WEB=http://127.0.0.1:$P/halo.txt"
$J redis-server --port 0 --unixsocket $W/redis.sock --save '' --daemonize yes --pidfile $W/redis.pid > /dev/null
$J ./azzuraphp -port $P -web public -fpm $W/php-fpm -pekerja 2 -memori 512 -kerja $W/tmp/kerja $W/situs > web.log 2>&1 &
trap 'kill $(cat $W/redis.pid) 2> /dev/null; pkill -u $U azzuraphp' EXIT; for i in $(seq 1 100); do curl -s -o /dev/null http://127.0.0.1:$P/halo.txt && break; sleep 0.1; done

$J ./php situs/public/index.php
$J ./php -d opcache.enable_cli=1 -d apc.enable_cli=1 -d opcache.jit=tracing -d opcache.jit_buffer_size=32M situs/public/index.php
curl -fsS -m 120 http://127.0.0.1:$P/ || { curl -s http://127.0.0.1:$P/; exit 1; }
echo 'echo 6 * 7;' | $J ./php -a | grep -qx 42 || { echo "php -a tidak jalan"; exit 1; }
$J ./php -d opcache.enable_cli=1 -d opcache.huge_code_pages=1 -r 'exit(0);' || { echo "opcache.huge_code_pages mematikan PHP"; exit 1; }
cek() { h=$($J ./php -r "echo json_encode([$2], JSON_UNESCAPED_UNICODE);" 2>&1 | tail -1); [ "$h" = "[$3]" ] || { echo "$1: $h, harusnya [$3]"; exit 1; }; echo "$1 beres"; }
cek 'tambalan PCRE2 (CVE-2026-103111)' "@preg_match('/((?(DEFINE)' . str_repeat('()\g{-1}', 1400) . ').{1}(?R)|)/', 'AAAAAA'), preg_last_error()" 'false,6'
cek 'ZIP dan sodium lengkap' "ZipArchive::isCompressionMethodSupported(ZipArchive::CM_ZSTD), ZipArchive::isEncryptionMethodSupported(ZipArchive::EM_AES_256), PHP_VERSION_ID < 80400 || function_exists('sodium_crypto_aead_aegis256_encrypt')" 'true,true,true'
cek 'fts3_tokenizer mati' "(new SQLite3(':memory:'))->querySingle(\"SELECT typeof(fts3_tokenizer('simple'))\")" '"null"'
cek 'XML dengan huruf windows-1251' "(string) simplexml_load_string('<?xml version=\"1.0\" encoding=\"windows-1251\"?><a>' . hex2bin('cff0e8') . '</a>')" '"При"'
cek 'alamat situs dengan ü' "curl_setopt_array(\$h = curl_init('http://münchen.test:$P/halo.txt'), [CURLOPT_RETURNTRANSFER => 1, CURLOPT_RESOLVE => ['xn--mnchen-3ya.test:$P:127.0.0.1']]), trim(curl_exec(\$h))" 'true,"halo"'
# Permintaan yang mati di tengah msgpack_pack tidak boleh merusak permintaan berikutnya di proses yang sama, apa pun isi memorinya,
# dan setelan kelas MessagePack-nya tidak boleh terbawa.
echo '<?php class Mati { function __serialize(): array { trigger_error("mati", E_USER_ERROR); } } if (isset($_GET["mati"])) { $m = new MessagePack; $m->setOption(MessagePack::OPT_FORCE_F32, true); $m->setOption(MessagePack::OPT_ASSOC, false); $m->setOption(MessagePack::OPT_PHPONLY, false); $m->pack([new Mati]); } for ($i = 0; $i < 3000; $i++) $a[] = str_repeat("x", (int) ($_GET["isi"] ?? 0)); echo bin2hex(msgpack_pack(["a" => [1, 0.5, (object) []]])), gettype(msgpack_unpack(hex2bin("81a16101")));' > tmp/mati.php
M=127.0.0.1:1${S}51; $J ./php -S $M tmp/mati.php > mati.log 2>&1 &
for i in $(seq 1 100); do curl -s -o /dev/null -m 5 $M && break; sleep 0.1; done
hasil=$(for x in 0 31 300; do curl -s -o /dev/null -m 20 "$M/?mati" || true; curl -s -m 20 "$M/?isi=$x" || true; echo; done | sort -u); pkill -KILL -u $U -f 'php -S' || true
[ "$hasil" = 81a1619301cb3fe000000000000081c0a8737464436c617373array ] || { tail -n 5 mati.log; echo "msgpack rusak sesudah permintaan mati: $hasil"; exit 1; }; echo "msgpack sesudah permintaan mati beres"

# Setiap ekstensi di lepas.txt dilepas satu per satu, lalu semuanya sekaligus. Yang membutuhkannya harus ikut hilang, dan sisanya tetap jalan
# tanpa pesan apa pun. Ekstensi inti tidak bisa dilepas.
modul() { AZZURA_TANPA=$1 ./php -m 2>&1 | grep -vE '^(\[|$)' | LC_ALL=C sort -u; }
semua=$(modul '') boleh=$(cat $AKAR/lepas.txt); [ "$(modul 'core,standard,spl,pcre,session,libxml,entah')" = "$semua" ] || { echo "ekstensi inti bisa dilepas"; exit 1; }
for x in $boleh "$boleh"; do
  case $x in igbinary | msgpack) ikut=redis;; mysqlnd) ikut='mysqli|pdo_mysql';; pdo) ikut='pdo_mysql|pdo_sqlite';; *) ikut=$x;; esac
  sisa=$(modul "$x"); harus=$(echo "$semua" | grep -vixE "$(echo $x | tr ' ' '|')|$ikut")
  [ "$sisa" = "$harus" ] || { echo "azzura.tanpa=$x:"; echo "$sisa" | grep -vxF "$harus"; echo "$harus" | grep -vxF "$sisa" | sed 's/^/ikut hilang: /'; exit 1; }
done
AZZURA_TANPA=$boleh $J ./php situs/public/index.php
# Skrip yang disimpan OPcache di disk sebelum ekstensinya dilepas tidak boleh dipakai lagi.
echo '<?php try { curl_init(); echo "ada "; } catch (Error $e) { echo "hilang"; }' > tmp/simpan.php; $J mkdir tmp/simpan
hasil=$(for x in '' curl; do AZZURA_TANPA=$x $J ./php -d opcache.enable_cli=1 -d opcache.file_cache=$W/tmp/simpan -d opcache.file_cache_only=1 -d opcache.file_update_protection=0 tmp/simpan.php; done)
[ "$hasil" = 'ada hilang' ] && [ $(ls tmp/simpan | wc -l) = 2 ] || { echo "simpanan OPcache dipakai lagi sesudah ekstensinya dilepas: $hasil"; exit 1; }
echo "setiap ekstensi di lepas.txt bisa dilepas"
