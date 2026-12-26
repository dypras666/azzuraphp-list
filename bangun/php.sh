#!/bin/sh
# Membangun PHP jadi satu program: isinya php dan php-fpm, semua ekstensi, OPcache, dan pustakanya. Pakai: sh bangun/php.sh <versi> siap|catat|jadi
#   siap   membuka sumbernya, menambal, lalu ./configure
#   catat  bangunan yang mencatat jalur kode yang sering dipakai, untuk dilatih dengan latih.sh
#   jadi   bangunan akhir memakai catatan itu (PGO) dan LTO
set -e
. "$(dirname "$0")/bersama.sh"
V=$1 S=${1%.*} K=$KERJA/php-$1 T=$AKAR/bangun
buat() { # buat <catatan log> <pilihan kompilasi>
  L=$(sed -n 's/^EXTRA_LIBS =//p' Makefile | sed 's/ -l\(m\|dl\|pthread\|rt\)\>//g')
  make -f Makefile -f $T/azzura.mk -j$PEKERJA LDFLAGS="$PENAUT" PUSTAKA="-L$AWAL/lib $L -llzma -lbz2 -lmd -lstdc++" PROF_FLAGS="$2" azzura/php > $1.log 2>&1 ||
    { grep -v 'mode=' $1.log | grep -E 'error|undefined|multiple definition' | sort -u | head -20; tail -n 4 $1.log; echo "PHP $V $1 GAGAL"; exit 1; }
  ln -f azzura/php azzura/php-fpm; ls -la azzura/php; echo "PHP $V $1 jadi"
}
PENAUT="-pie -Wl,-z,pack-relative-relocs -static-libgcc -Wl,-O1 -Wl,--gc-sections -Wl,-z,relro -Wl,-z,now -Wl,--hash-style=gnu -Wl,--fix-cortex-a53-835769 -Wl,--fix-cortex-a53-843419"
case $2 in
siap)
  rm -rf $K; mkdir -p $K; tar -xJf $UNDUH/php-$V.tar.xz -C $K --strip-components=1; cd $K
  for p in apcu igbinary msgpack redis; do f=$(sumber $p); mkdir ext/$p; tar -xzf $UNDUH/$f -C ext/$p --strip-components=1 --no-same-owner ${f%.tgz}; done
  # PCRE2 di dalam PHP tertinggal dari tambalan keamanannya sendiri. Kalau PHP mengganti versinya, tambalan untuk versi itu harus dibuat dulu.
  p=$(sed -n 's/^#define PCRE2_M[AI][JN]OR *\([0-9]*\).*/\1/p' ext/pcre/pcre2lib/pcre2.h | paste -sd.); patch -p1 -F0 -s < $T/pcre2-$p.patch
  for p in igbinary msgpack; do f=$(sumber $p); patch -p1 -F0 -s -d ext/$p < $T/${f%.tgz}.patch; done
  python3 -I $T/tambal.py $K; mkdir azzura; cp $T/utama.c azzura/
  rm -f configure; ./buildconf --force > siap.log 2>&1 || { tail -20 siap.log; exit 1; }
  # Berupa skrip, karena pilihan di dalam PKG_CONFIG dibuang redis, lalu semua pustaka sesudahnya dicari tanpa --static.
  printf '#!/bin/sh\nexec pkg-config --static "$@"\n' > azzura/pkg-config; chmod 755 azzura/pkg-config
  E=/opt/azzurapanel/php/$S
  PHP_UNAME="Linux aarch64" PHP_BUILD_SYSTEM="Debian 13" PHP_BUILD_PROVIDER=https://github.com/dypras666/azzuraphp-mesin PKG_CONFIG=$K/azzura/pkg-config CFLAGS="$DASAR" CXXFLAGS="$DASAR" LDFLAGS="$PENAUT" ./configure --host=$A --prefix=$E --bindir=$E --with-config-file-path=$E --with-config-file-scan-dir= --with-libdir=lib/$A \
    --disable-cgi --disable-phpdbg --disable-huge-code-pages --enable-fpm --without-pear --enable-bcmath --enable-calendar --with-curl --enable-exif --enable-ftp --enable-gd --with-avif --with-webp --with-jpeg --with-freetype --with-gettext --with-gmp \
    --enable-intl --enable-mbstring --with-mysqli --with-pdo-mysql --with-mysql-sock=/run/mysqld/mysqld.sock --with-openssl --with-password-argon2 --enable-pcntl --with-libedit --enable-soap --enable-sockets --with-sodium --with-zip --with-zlib \
    --enable-apcu --enable-igbinary --with-msgpack --enable-redis --enable-redis-igbinary --enable-redis-msgpack --enable-redis-lzf --enable-redis-lz4 --with-liblz4 --enable-redis-zstd --with-libzstd >> siap.log 2>&1 || { tail -25 siap.log; exit 1; }
  echo "PHP $V siap";;
catat) cd $K; find . \( -name '*.gcda' -o -name '*.gcno' \) -delete; buat catat "-fprofile-generate -fprofile-update=single";;
jadi)
  cd $K; [ "$(find . -name '*.gcda' | wc -l)" -gt 300 ] || { echo "catatan latihannya belum ada, jalankan latih.sh dulu"; exit 1; }
  find . \( -name '*.lo' -o -name '*.o' -o -name '*.gcno' \) -delete; rm -f azzura/php azzura/php-fpm
  buat jadi "-fprofile-use -fprofile-correction -fprofile-partial-training -Wno-missing-profile -flto=$PEKERJA -fno-fat-lto-objects -flto-partition=balanced";;
*) sed -n '2,5p' "$0"; exit 1;;
esac
