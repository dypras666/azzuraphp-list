#!/bin/sh
# Memeriksa hasil bangunan, lalu mengemasnya ke hasil/php-<versi>-linux-arm64.tar.gz. Kode sumber PHP-nya ikut disalin, karena libmbfl dan
# libbcmath di dalamnya berlisensi LGPL. Pakai: sh bangun/susun.sh <versi>
set -e
. "$(dirname "$0")/bersama.sh"
V=$1 K=$KERJA/php-$1 D=$KERJA/susun-$1 N=php-$1-linux-arm64.tar.gz REPO=https://github.com/dypras666/azzuraphp-mesin; rm -rf $D; mkdir -p $D; cd $D
$STRIP -o php $K/azzura/php

# Yang boleh diminta dari sistem hanya glibc.
butuh=$($A-readelf -d php | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | grep -vE '^(libc|libm|libresolv)\.so\.|^ld-linux-aarch64' | tr '\n' ' ')
[ -z "$butuh" ] || { echo "masih butuh pustaka lain: $butuh"; exit 1; }
$A-readelf -h php | grep -q 'DYN' || { echo "bukan PIE"; exit 1; }
glibc=$($A-objdump -T php | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail -1)
modul=$(./php -n -m | grep -vE '^(\[|$)' | LC_ALL=C sort -u | tr '\n' ' ' | sed 's/ $//')
# Sejak PHP 8.5, uri dan lexbor selalu ada.
case $V in 8.[34].*) harus=$(cat $AKAR/modul.txt);; *) harus=$(sed 's/ libxml / lexbor&/; s/ xml / uri&/' $AKAR/modul.txt);; esac
[ "$modul" = "$harus" ] || { echo "daftar modulnya berbeda: $modul"; exit 1; }
./php -n -v | head -1 | grep -q "^PHP $V (cli).*(NTS" || { ./php -n -v; exit 1; }
./php -n -i | grep -qx 'Build System => Debian 13' || { echo "nama mesin yang membangunnya ikut tercatat"; exit 1; }
[ -z "$(./php -n -d azzura.tanpa=intl,gd -m | grep -E '^(intl|gd)$')" ] || { echo "azzura.tanpa tidak jalan"; exit 1; }
./php -n $AKAR/bangun/latih/cli.php

berkas="php-$V.tar.xz $(sed -n 's/^[0-9a-f]\{64\}  //p' $AKAR/sumber.txt | sed 's/.*[#/]//' | grep -vE '^(php|wordpress|azzuraphp|composer|icu)-' | tr '\n' ' ')"
paket="libssl-dev zlib1g-dev libicu-dev libpng-dev libjpeg62-turbo-dev libwebp-dev libfreetype-dev libgmp-dev libedit-dev libncurses-dev liblz4-dev libzstd-dev libbz2-dev liblzma-dev libbrotli-dev libnghttp2-dev libidn2-dev libunistring-dev libxxhash-dev libbsd-dev libmd-dev libstdc++-14-dev"
{
  echo "PHP $V untuk Linux arm64, dibangun $(date -u +%F) dari $REPO"
  echo "Butuh $glibc ke atas. Kompilasi: $DASAR, PGO, LTO"; echo
  echo "This product includes PHP software, freely available from <http://www.php.net/software/>."
  echo "This software is based in part on the work of the FreeType Team (https://freetype.org) and of the Independent JPEG Group."
  echo "PHP, apcu, dan redis dipakai di bawah PHP License versi 4, dan Zend Engine di bawah Zend Engine License versi 3."
  echo "Program ini memuat GMP, libidn2, dan libunistring (LGPL 3 atau lebih baru), libbcmath (LGPL 2 atau lebih baru), dan libmbfl (LGPL 2.1). Semuanya boleh diubah, lalu programnya dibangun ulang dengan resep di $REPO."
  echo "Kode sumber libbcmath dan libmbfl ada di php-$V.tar.xz di rilis yang sama. Kode sumber GMP, libidn2, dan libunistring ada di:"
  for p in gmp libidn2 libunistring; do echo "  https://snapshot.debian.org/package/$p/$(dpkg-query -W -f '${source:Version}' lib${p#lib}-dev:arm64 | sed 's/:/%3A/; s/+/%2B/g')/"; done
  echo "SQLite tidak berlisensi karena domain publik. Teks lengkap lisensi yang lain ada di lisensi.txt."; echo; echo "Dari kode sumber:"; for f in $berkas; do echo "  $f"; done
  echo; echo "Pustaka statis Debian 13:"; for p in $paket; do dpkg-query -W -f '  ${source:Package} ${source:Version}\n' $p:arm64; done | sort -u
} > isi.txt
# Lisensi semua yang ikut di dalam program: dari berkas lisensinya, dari kepala berkas kodenya, dari paket Debian-nya, lalu teks lisensi umum yang
# dirujuk paket itu.
rm -rf l s; mkdir l s
for f in $berkas; do
  tar -xf $UNDUH/$f -C s --no-same-owner; case $f in sqlite-*) continue;; esac
  tar -tf $UNDUH/$f | grep -iE '/((licen[sc]e|copying|copyright|notice|patents)[^/]*|readme\.redist\.bins|dynasm\.lua)$' | grep -vE '/(tests|win32|oci8|googletest)/' > l.txt || { echo "$f tanpa lisensi"; exit 1; }
  tar -xf $UNDUH/$f -C l --no-same-owner -T l.txt
done
{
  printf '======== PHP License versi 4 dan Zend Engine License versi 3\n\n'; cat $AKAR/bangun/lisensi-php-4.txt; printf '\n======== ICU\n\n'; cat $UNDUH/$(sumber icu)
  find l -type f | LC_ALL=C sort | while read -r f; do
    printf '\n======== %s\n\n' "${f#l/}"; case $f in *.lua) sed -n '/DynASM\. /,/mit-license/p' $f;; *) cat $f;; esac
  done
  python3 -I $AKAR/bangun/kepala.py s
  for p in $paket; do printf '\n======== Debian: %s\n\n' $p; cat /usr/share/doc/$p/copyright; done
  for f in $(for p in $paket; do grep -oh '/usr/share/common-licenses/[A-Za-z0-9.-]*[A-Za-z0-9]' /usr/share/doc/$p/copyright || true; done | sort -u | xargs readlink -f | sort -u); do printf '\n======== %s\n\n' ${f##*/}; cat $f; done
} > lisensi.txt
rm -rf l s l.txt
for x in cjdict 'Daniel Veillard' libunistring 'Lucent Technologies' 'Alliance for Open Media Patent' 'GNU LESSER GENERAL PUBLIC LICENSE' 'GCC RUNTIME LIBRARY EXCEPTION' md5crypt; do grep -qi "$x" lisensi.txt || { echo "lisensi.txt tidak memuat $x"; exit 1; }; done
tar --sort=name --owner=0 --group=0 --numeric-owner -cf isi.tar php isi.txt lisensi.txt; gzip -9nc isi.tar > $HASIL/$N; rm isi.tar
tar -xzOf $HASIL/$N php | cmp - php
cp $UNDUH/php-$V.tar.xz $HASIL/; cd $HASIL; for f in $N php-$V.tar.xz; do sha256sum $f > $f.sha256; done; ls -la $D $HASIL/php-$V*; cat $D/isi.txt
