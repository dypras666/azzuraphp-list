#!/bin/sh
# Melatih bangunan yang mencatat: WordPress, Laravel, dan aplikasi kecil dilayani azzuraphp, ditambah Composer dan skrip di terminal.
# Pustaka Laravel tidak dipatok, jadi semuanya berjalan sebagai pengguna biasa. Yang bisa ditulis pengguna itu hanya folder situs, tmp, dan
# rumah miliknya, ditambah berkas catatan yang sudah dibuatkan di folder sumber. Pakai: sh bangun/latih.sh <versi> [putaran]
set -e
. "$(dirname "$0")/bersama.sh"
V=$1 N=${2:-12} S=$(echo ${1%.*} | tr -d .) K=$KERJA/php-$1 W=$KERJA/latih-$1 T=$AKAR/bangun/latih; U=latih$S P=1${S}00
pengguna $U
find $K -name '*.gcda' -delete; { find $K -name '*.o'; echo $K/azzura/php-utama.o; } | sed 's/o$/gcda/' | xargs touch; find $K -name '*.gcda' -exec chown $U {} +
rm -rf $W; mkdir -p $W/situs/umum/public $W/tmp $W/rumah; cd $W
cp $UNDUH/$(sumber azzuraphp) azzuraphp; chmod 755 azzuraphp; cp $UNDUH/$(sumber composer) composer.phar; cp $T/cli.php .
sed "s/latihan/$U/g" $T/umum.php > situs/umum/public/index.php; echo halo > situs/umum/public/halo.txt
tar -xzf $UNDUH/$(sumber wordpress) -C situs --no-same-owner
printf 'openssl.cafile=/etc/ssl/certs/ca-certificates.crt\ncurl.cainfo=/etc/ssl/certs/ca-certificates.crt\nmysqli.default_socket=/run/mysqld/mysqld.sock\npdo_mysql.default_socket=/run/mysqld/mysqld.sock\n' > php.ini
for n in php php-fpm; do printf '#!/bin/sh\nexport PHPRC=%s\nexec %s "$@"\n' $W/php.ini $K/azzura/$n > $n; chmod 755 $n; done
maria; mariadb -e "DROP DATABASE IF EXISTS $U; DROP DATABASE IF EXISTS wp$S; CREATE DATABASE $U CHARACTER SET utf8mb4; CREATE DATABASE wp$S CHARACTER SET utf8mb4; CREATE USER IF NOT EXISTS $U@localhost IDENTIFIED BY '$U'; GRANT ALL ON $U.* TO $U@localhost; GRANT ALL ON wp$S.* TO $U@localhost"
{ printf '<?php\n'; for x in "DB_NAME wp$S" "DB_USER $U" "DB_PASSWORD $U" "DB_HOST localhost" "DB_CHARSET utf8mb4" "DB_COLLATE "; do echo "define('${x%% *}', '${x#* }');"; done
  for k in AUTH SECURE_AUTH LOGGED_IN NONCE; do echo "define('${k}_KEY', 'latihan-$k'); define('${k}_SALT', 'garam-$k');"; done
  echo "define('WP_HTTP_BLOCK_EXTERNAL', true); define('DISABLE_WP_CRON', true); \$table_prefix = 'wp_'; if (!defined('ABSPATH')) define('ABSPATH', __DIR__ . '/'); require_once ABSPATH . 'wp-settings.php';"; } > situs/wordpress/wp-config.php
chown -R $U situs tmp rumah; SEBAGAI="runuser -u $U -- env -i HOME=$W/rumah TMPDIR=$W/tmp PATH=$W:/usr/bin:/bin"
bocor=$($SEBAGAI find $K $W $AKAR $UNDUH /var/run/docker.sock \( -path $W/situs -o -path $W/tmp -o -path $W/rumah \) -prune -o ! -type l ! -name '*.gcda' -writable -print 2> /dev/null | head -5)
[ -z "$bocor" ] || { echo "masih bisa ditulis pengguna latihan:"; echo "$bocor"; exit 1; }

# Composer dijalankan PHP yang sedang dilatih, seperti di STB.
(cd situs; $SEBAGAI php ../composer.phar create-project --no-interaction --no-progress --prefer-dist --no-dev laravel/laravel laravel) > composer.log 2>&1 || { tail -20 composer.log; exit 1; }
i=0; for s in wordpress:. laravel:public umum:public; do $SEBAGAI ./azzuraphp -port $((P + i)) -web ${s#*:} -fpm $W/php-fpm -pekerja 2 -memori 512 -kerja $W/tmp/$i $W/situs/${s%%:*} > ${s%%:*}.log 2>&1 & i=$((i + 1)); done
HW=http://127.0.0.1:$P HL=http://127.0.0.1:$((P + 1)) HA=http://127.0.0.1:$((P + 2))
for u in $HW/license.txt $HL/robots.txt $HA/halo.txt; do for i in $(seq 1 240); do curl -fs -o /dev/null $u && continue 2; sleep 0.5; done; echo "$u tidak menjawab"; exit 1; done
c() { curl -s -m 120 -o /dev/null -w '%{http_code}\n' "$@" >> kode; }
harus200() { n=$1; shift; k200=$(curl -s -m 120 -o /dev/null -w '%{http_code}, %{size_download} byte' "$@"); echo "$n $k200"; case $k200 in 200,*) ;; *) exit 1;; esac; }
wordpress() {
  k="-b kuki -c kuki"; c $k --data-urlencode "weblog_title=Latihan" -d "user_name=latihan&admin_password=latihan-pgo&admin_password2=latihan-pgo&pw_weak=1&admin_email=latihan@example.com&blog_public=0" "$HW/wp-admin/install.php?step=2"
  c $k $HW/wp-login.php; c $k -d "log=latihan&pwd=latihan-pgo&wp-submit=Masuk&testcookie=1" $HW/wp-login.php
  for i in $(seq 1 $N); do
    for u in / "/?p=1" "/?page_id=2" "/?s=halo" "/?feed=rss2" "/?rest_route=/wp/v2/posts" /tidak-ada; do c $HW$u; done
    [ $((i % 4)) != 1 ] || for u in /wp-admin/ /wp-admin/edit.php /wp-admin/post-new.php /wp-admin/options-general.php; do c $k $HW$u; done
  done
  harus200 WordPress $HW/; harus200 "WordPress, halaman pengelola" $k $HW/wp-admin/
}
laravel() { for i in $(seq 1 $((N * 4))); do c -b kl -c kl $HL/; c $HL/up; done; harus200 Laravel $HL/; }
umum() {
  c "$HA/?siap=1&r=isi"
  for i in $(seq 1 $((N * 6))); do
    c -b ku -c ku "$HA/?q=ma"; c "$HA/?r=api/barang/$i&tiru=1"; c "$HA/?r=laporan"; [ $((i % 3)) != 0 ] || c "$HA/?r=teks"
    c -H 'Content-Type: application/json' -d "{\"isi\":[{\"barang\":$i,\"jumlah\":2},{\"barang\":$((i + 9)),\"jumlah\":1},{\"barang\":$((i + 40)),\"jumlah\":3}]}" "$HA/?r=api/jual&tiru=$((i % 2))"
  done
  harus200 "aplikasi kecil" "$HA/?r=api/barang/7"
}
terminal() { $SEBAGAI php cli.php; cd situs/laravel; $SEBAGAI php artisan route:list | tail -2; $SEBAGAI php artisan about --only=environment | head -3; }
wordpress & a=$!; laravel & b=$!; umum & d=$!; terminal & e=$!; wait $a; wait $b; wait $d; wait $e
echo "jawaban: $(sort kode | uniq -c | awk '{printf "%s%s kali %s", (NR > 1 ? ", " : ""), $1, $2}')"; ! grep -E '^(000|5)' kode > /dev/null || { echo "ada halaman yang gagal"; exit 1; }

# Catatannya baru ditulis saat prosesnya selesai dengan baik. PHP-FPM yang diminta berhenti langsung membunuh pekerja yang masih menulis,
# jadi pekerjanya diminta berhenti lebih dulu. azzuraphp melepas pekerja yang menganggur sesudah 10 detik.
tunggu() { for i in $(seq 1 240); do pgrep "$@" php-fpm > /dev/null || return 0; sleep 0.5; done; echo "PHP-FPM tidak mau berhenti"; exit 1; }
induk=$(pgrep -d, -P $(pgrep -d, -u $U azzuraphp) php-fpm)
pkill -QUIT -P $induk php-fpm || true; tunggu -P $induk; pkill -QUIT -u $U php-fpm || true; tunggu -u $U; pkill -KILL -u $U || true; sleep 1
! pgrep -r D,R,S,T -u $U -a || { echo "masih ada proses milik $U"; exit 1; }
find $K -name '*.gcda' -empty -delete; find $K -name '*.gcda' -exec chown 0:0 {} +

# Latihan yang tidak tercatat lengkap tetap menghasilkan PHP yang lulus semua uji, hanya saja kurang hemat. Jadi harus ketahuan di sini.
lihat() { $A-gcov-dump-14 -l $K/$1.gcda; }
proses=$(lihat Zend/zend_execute | sed -n 's/.*runs=\([0-9]*\).*/\1/p' | head -1)
web=$(lihat sapi/fpm/fpm/fpm_request | awk '/COUNTERS arcs/ {a = 1; next} /FUNCTION|COUNTERS|SUMMARY/ {a = 0} a {for (i = 2; i <= NF; i++) if ($i ~ /^[1-9][0-9]*$/) n[$i]++}
  END {for (x in n) if (n[x] > n[m]) m = x; print m + 0}') # angka yang paling sering muncul di sana adalah jumlah permintaannya
echo "catatan: $(find $K -name '*.gcda' | wc -l) berkas dari $proses proses, $web permintaan web"
[ "$proses" -ge 10 ] && [ "$web" -ge $((N * 42)) ] || { echo "latihannya tidak tercatat lengkap"; exit 1; }
