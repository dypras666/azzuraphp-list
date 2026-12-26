#!/bin/sh
# Pustaka statis yang tidak ada di Debian, yang di Debian terlalu tua, atau yang di sana membawa terlalu banyak pustaka lain.
# Pakai: sh bangun/pustaka.sh [nama...]
set -e
. "$(dirname "$0")/bersama.sh"
buka() { tar -xf "$UNDUH/$(sumber $1)" -C $K --strip-components=1; cd $K; }
cm() {
  cmake -G Ninja -S $K -B $K/hasil -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64 -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX -DCMAKE_AR=/usr/bin/$AR -DCMAKE_RANLIB=/usr/bin/$RANLIB -DCMAKE_LIBRARY_ARCHITECTURE=$A \
    -DCMAKE_INSTALL_PREFIX=$AWAL -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_PREFIX_PATH=$AWAL -DBUILD_SHARED_LIBS=OFF -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS_RELEASE="$DASAR -DNDEBUG" -DCMAKE_CXX_FLAGS_RELEASE="$DASAR -DNDEBUG" "$@"
  cmake --build $K/hasil -j$PEKERJA; cmake --install $K/hasil
}
bangun() {
  case $1 in
  onig) buka onig; ./configure --host=$A --prefix=$AWAL --disable-shared --enable-static CFLAGS="$DASAR"; make -j$PEKERJA; make install;;
  curl) buka curl
    ./configure --host=$A --prefix=$AWAL --disable-shared --enable-static --with-openssl --with-zlib --with-nghttp2 --with-brotli --with-zstd --with-ca-path=/etc/ssl/certs --with-ca-bundle=/etc/ssl/certs/ca-certificates.crt \
      --with-libidn2 --without-libpsl --without-libssh2 --without-librtmp --without-gssapi --without-nghttp3 --without-ngtcp2 --disable-ldap --disable-ldaps --disable-manual --disable-docs --disable-ares CFLAGS="$DASAR"
    make -j$PEKERJA -C lib; make -C lib install; make -C include install; make install-pkgconfigDATA;;
  xml) buka libxml2 # PHP tanpa ZTS hanya punya satu utas
    ./configure --host=$A --prefix=$AWAL --disable-shared --enable-static --with-icu --without-threads --without-python --without-modules --without-debug CFLAGS="$DASAR"
    make -j$PEKERJA libxml2.la; make install-libLTLIBRARIES install-pkgconfigDATA; make -C include install;;
  sqlite) buka sqlite-autoconf # Tidak seperti di Debian, fts3_tokenizer() mati, karena fungsi SQL itu bisa mengganti alamat kode di dalam prosesnya.
    # Di rilis 3.55.0, beberapa kueri biasa dijawab salah tanpa galat atau menjatuhkan prosesnya, jadi tambalan resminya dipasang. FTS5 mati sampai lima celahnya diperbaiki di rilis SQLite.
    patch -p1 -F0 -s < $AKAR/bangun/sqlite-$(cat VERSION).patch
    $CC $DASAR -DNDEBUG $(printf -- '-DSQLITE_%s ' THREADSAFE=0 DEFAULT_MEMSTATUS=0 ENABLE_COLUMN_METADATA ENABLE_FTS3 ENABLE_FTS3_PARENTHESIS ENABLE_FTS4 ENABLE_MATH_FUNCTIONS ENABLE_PERCENTILE ENABLE_RTREE) \
      $(printf -- '-DHAVE_%s=1 ' FDATASYNC GMTIME_R INTTYPES_H ISNAN LOCALTIME_R MALLOC_H MALLOC_USABLE_SIZE POSIX_FALLOCATE STDINT_H STRCHRNUL) -c sqlite3.c -o sqlite3.o
    rm -f $AWAL/lib/libsqlite3.a; $AR rcs $AWAL/lib/libsqlite3.a sqlite3.o; cp sqlite3.h sqlite3ext.h $AWAL/include/
    printf 'Name: SQLite\nDescription: SQLite\nVersion: %s\nLibs: -L%s -lsqlite3 -lm\nCflags: -I%s\n' $(cat VERSION) $AWAL/lib $AWAL/include > $AWAL/lib/pkgconfig/sqlite3.pc;;
  zip) buka libzip; cm -DBUILD_TOOLS=OFF -DBUILD_REGRESS=OFF -DBUILD_OSSFUZZ=OFF -DBUILD_EXAMPLES=OFF -DBUILD_DOC=OFF -DENABLE_GNUTLS=OFF -DENABLE_MBEDTLS=OFF -DENABLE_COMMONCRYPTO=OFF -DENABLE_BZIP2=ON -DENABLE_LZMA=ON -DENABLE_ZSTD=ON;;
  avif) buka libaom; cm -DENABLE_TESTS=0 -DENABLE_EXAMPLES=0 -DENABLE_TOOLS=0 -DENABLE_DOCS=0 -DCONFIG_AV1_HIGHBITDEPTH=1 -DAOM_TARGET_CPU=arm64
    rm -rf $K; mkdir $K; buka libavif; cm -DAVIF_CODEC_AOM=SYSTEM -DAVIF_LIBYUV=OFF -DAVIF_LIBSHARPYUV=OFF -DAVIF_BUILD_APPS=OFF -DAVIF_BUILD_TESTS=OFF -DAVIF_BUILD_EXAMPLES=OFF;;
  argon2) buka argon2; for f in argon2 core encoding ref thread blake2/blake2b; do $CC $DASAR -std=c89 -pthread -Iinclude -Isrc -c src/$f.c -o ${f##*/}.o; done
    # Nama fungsi dalamnya sama dengan milik libsodium, jadi hanya fungsi argon2_* yang dibiarkan terlihat.
    $A-ld -r -o satu.o argon2.o core.o encoding.o ref.o thread.o blake2b.o; $A-objcopy -w --keep-global-symbol='argon2*' satu.o; rm -f $AWAL/lib/libargon2.a; $AR rcs $AWAL/lib/libargon2.a satu.o; cp include/argon2.h $AWAL/include/
    printf 'Name: libargon2\nDescription: argon2\nVersion: 20190702\nLibs: -L%s -largon2 -lpthread\nCflags: -I%s\n' $AWAL/lib $AWAL/include > $AWAL/lib/pkgconfig/libargon2.pc;;
  sodium) buka libsodium; ./configure --host=$A --prefix=$AWAL --disable-shared --enable-static CFLAGS="$DASAR"; make -j$PEKERJA; make install
    # Fungsi argon2 di dalamnya diberi nama lain, karena argumennya berbeda dengan milik libargon2.
    $A-nm -g --defined-only $AWAL/lib/libsodium.a 2> /dev/null | awk '$3 ~ /^argon2/ {print $3, "sodium_dalam_" $3}' | sort -u > peta; [ -s peta ]; $A-objcopy --redefine-syms=peta $AWAL/lib/libsodium.a;;
  *) echo "tidak kenal $1"; return 1;;
  esac
}
if [ "$1" = -satu ]; then K=$KERJA/pustaka-$2; rm -rf $K; mkdir -p $K; bangun $2; exit; fi
[ $# -gt 0 ] || set -- onig argon2 sodium zip sqlite xml curl avif
for n in "$@"; do
  if sh "$0" -satu $n > $KERJA/pustaka-$n.log 2>&1; then echo "$n jadi"; else tail -30 $KERJA/pustaka-$n.log; echo "$n GAGAL"; exit 1; fi
done
