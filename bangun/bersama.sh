# Setelan bersama untuk semua skrip bangun. Bisa dijalankan di Debian 13 arm64, atau di Debian 13 amd64 dengan qemu-user.
export LC_ALL=C # tanpa ini, bahasa yang belum terpasang mematikan Redis di uji.sh
AKAR=$(cd "$(dirname "$0")/.." && pwd)
export AKAR UNDUH=${UNDUH:-$AKAR/unduh} KERJA=${KERJA:-/srv/mesin-php} HASIL=${HASIL:-$AKAR/hasil}
export AWAL=$KERJA/awal A=aarch64-linux-gnu PEKERJA=${PEKERJA:-$(nproc)}
export CC=$A-gcc-14 CXX=$A-g++-14 AR=$A-gcc-ar-14 RANLIB=$A-gcc-ranlib-14 NM=$A-gcc-nm-14 STRIP=$A-strip
export PKG_CONFIG_LIBDIR=$AWAL/lib/pkgconfig:/usr/lib/$A/pkgconfig:/usr/share/pkgconfig
# Cortex-A53 lama punya cacat 835769 dan 843419, jadi penangkalnya selalu dinyalakan. Perintahnya tetap ARMv8-A dasar.
export DASAR="-O2 -pipe -fPIE -mtune=cortex-a53 -mfix-cortex-a53-835769 -mfix-cortex-a53-843419 -fno-plt -fstack-protector-strong -fstack-clash-protection -D_FORTIFY_SOURCE=2 -ffunction-sections -fdata-sections"
mkdir -p "$UNDUH" "$HASIL" "$AWAL/lib/pkgconfig" "$AWAL/include"
sumber() { sed -n 's/^[0-9a-f]\{64\}  //p' "$AKAR/sumber.txt" | sed 's/.*[#/]//' | grep "^$1-[0-9]" | head -1; } # nama berkas sumber menurut awalannya
pengguna() { id $1 > /dev/null 2>&1 || useradd -M -u 60${1#latih} $1; } # nomornya jauh dari nomor yang dipakai mesin tempat kontainernya berjalan
maria() { # menyalakan MariaDB sementara untuk latihan dan uji, kalau belum jalan
  mariadb -e 'SELECT 1' > /dev/null 2>&1 && return
  mkdir -p /run/mysqld $KERJA/db; chown mysql: /run/mysqld $KERJA/db; [ -d $KERJA/db/mysql ] || mariadb-install-db --user=mysql --datadir=$KERJA/db > /dev/null
  mariadbd --user=mysql --datadir=$KERJA/db --skip-networking --socket=/run/mysqld/mysqld.sock > $KERJA/db.log 2>&1 &
  for i in $(seq 1 60); do mariadb -e 'SELECT 1' > /dev/null 2>&1 && return; sleep 0.5; done; return 1
}
