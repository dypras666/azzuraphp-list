#!/bin/sh
# Menjalankan uji bawaan PHP pada hasil susun.sh, supaya salah kompilasi ketahuan. Yang boleh gagal ditulis di uji/bawaan.txt.
# Pakai: sh bangun/bawaan.sh <versi> [folder atau berkas uji...]
set -e
. "$(dirname "$0")/bersama.sh"
V=$1 S=$(echo ${1%.*} | tr -d .) K=$KERJA/php-$1 D=$KERJA/susun-$1 W=$KERJA/bawaan-$1; U=latih$S; shift; pilihan=$#
[ $# -gt 0 ] || set -- Zend tests ext sapi/cli sapi/fpm
pengguna $U
rm -rf $W; mkdir -p $W/bin $W/sbin $W/tmp; ln -f $D/php $W/bin/php; ln -f $D/php $W/sbin/php-fpm; chown -R $U $K $W; cd $K
uji() { # uji <pekerja> <folder atau berkas uji...>
  n=$1; shift; rm -f $W/hasil.txt
  # Uji yang gagal tidak mengubah kode akhirnya, jadi kode galat berarti penjalan ujinya sendiri yang mati.
  runuser -u $U -- env -i PATH="$PATH" HOME=$W TMPDIR=$W/tmp NO_INTERACTION=1 SKIP_ONLINE_TESTS=1 SKIP_PERF_SENSITIVE=1 REPORT_EXIT_STATUS=0 TEST_PHP_SRCDIR=$K TEST_PHP_EXECUTABLE=$W/bin/php \
    $W/bin/php -n run-tests.php -q -j$n --set-timeout 120 -d opcache.enable_cli=1 -W $W/hasil.txt "$@" > $W/log.txt 2>&1 || { tail -20 $W/log.txt; echo "run-tests.php berhenti sebelum selesai"; exit 1; }
  sed -n "s#^\(FAILED\|BORKED\|LEAKED\)[[:space:]]*\(\# \)\{0,1\}\($K/\)\{0,1\}##p" $W/hasil.txt | sort -u > $W/gagal.txt
}
uji $PEKERJA "$@"; lulus=$(grep -c ^PASSED $W/hasil.txt || true)
echo "PHP $V: $lulus lulus, $(grep -c ^SKIPPED $W/hasil.txt || true) dilewati, $(wc -l < $W/gagal.txt) gagal"
[ $pilihan -gt 0 ] || [ $lulus -ge 10000 ] || { echo "terlalu sedikit uji yang jalan"; exit 1; }
# Yang gagal diulang sendirian, karena sebagian uji bergantung pada waktu.
for i in 1 2; do
  [ -s $W/gagal.txt ] || break
  n=$(wc -l < $W/gagal.txt); uji 1 $(cat $W/gagal.txt); [ $(wc -l < $W/hasil.txt) -ge $n ] || { echo "ada uji yang tidak ikut diulang"; exit 1; }
done
k=0
while read -r t; do
  if grep -q "^$t " $AKAR/uji/bawaan.txt; then echo "dimaklumi: $(grep "^$t " $AKAR/uji/bawaan.txt)"; else k=1; echo "GAGAL: $t"; head -40 ${t%.phpt}.diff 2> /dev/null || true; fi
done < $W/gagal.txt
exit $k
