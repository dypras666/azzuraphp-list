#!/bin/sh
# Memasang alat dan pustaka Debian 13 yang dibutuhkan, lalu mengunduh sumbernya. Pakai: sh bangun/siap.sh
set -e
. "$(dirname "$0")/bersama.sh"
export DEBIAN_FRONTEND=noninteractive
P="apt-get install -y -q --no-install-recommends"
if [ "$(dpkg --print-architecture)" = arm64 ]; then S=""; apt-get update -q --error-on=any; $P gcc-14 g++-14 binutils
else S=":arm64"; dpkg --add-architecture arm64; apt-get update -q --error-on=any; $P gcc-14-$A g++-14-$A binutils-$A qemu-user qemu-user-binfmt; fi
$P ca-certificates curl xz-utils bzip2 patch file make autoconf automake libtool bison re2c pkg-config cmake ninja-build python3 procps mariadb-server redis-server
$P $(for p in libc6 zlib1g libssl libicu libpng libjpeg62-turbo libwebp libfreetype libgmp libedit libncurses liblz4 libzstd libbz2 liblzma libbrotli libnghttp2 libidn2 libunistring libxxhash libbsd libstdc++-14; do echo $p-dev$S; done)
grep -E '^[0-9a-f]{64}  ' "$AKAR/sumber.txt" | while read -r cap alamat; do
  f=$UNDUH/${alamat##*[/#]}
  echo "$cap  $f" | sha256sum -c > /dev/null 2>&1 || curl -fsSL --retry 3 -o "$f" "${alamat%%#*}"
  echo "$cap  $f" | sha256sum -c
done
