#!/bin/bash
# Builds the finished programs for Windows and Linux on a Linux computer, and tells their sizes.
#   voice/build.sh FOLDER-FOR-THE-PROGRAMS
# Needs: Rust with the target x86_64-pc-windows-gnu, and from apt gcc, gcc-mingw-w64-x86-64-win32 and dpkg.
set -euo pipefail
out=$(mkdir -p "$1" && cd "$1" && pwd)
cd "$(dirname "$0")"
./get-tinyasr.sh
target=${CARGO_TARGET_DIR:-$PWD/target}
jobs=${CARGO_BUILD_JOBS:-$(nproc)}

# A Linux program asks for the C library that it was linked with, or a newer one. So it is linked with the one of Ubuntu 20.04 (glibc 2.31).
old=$target/glibc-2.31
if [ ! -e "$old/ready" ]; then
  mkdir -p "$old"
  while read -r sum file; do
    curl -fsSL --retry 3 --max-time 600 -o "$old/one.deb" "http://archive.ubuntu.com/ubuntu/pool/main/g/$file"
    echo "$sum *$old/one.deb" | sha256sum -c --quiet
    dpkg-deb -x "$old/one.deb" "$old"
  done <<'EOF'
1b2281aac4935dfea1f89dfc19e445fdbb45303202af60679ccb8bf035f081a0 glibc/libc6_2.31-0ubuntu9.18_amd64.deb
11029900f2315b93ce487792ae1bf15f0927e5e50880c091e6a440b14d4e164a glibc/libc6-dev_2.31-0ubuntu9.18_amd64.deb
4aa7b9c9f3225df65a750ae0ff5c890fc6108c82a609b3c5abd45d211838bf3c gcc-10/libgcc-s1_10.5.0-1ubuntu1~20.04_amd64.deb
EOF
  # The linker looks for these names. Those in the packages lead to /lib of a whole system and not into this folder.
  mkdir -p "$old/link"
  for lib in libgcc_s:1 libutil:1 librt:1 libpthread:0 libm:6 libdl:2; do
    ln -sf "../lib/x86_64-linux-gnu/${lib%:*}.so.${lib#*:}" "$old/link/${lib%:*}.so"
  done
  echo "GROUP($old/lib/x86_64-linux-gnu/libc.so.6 $old/usr/lib/x86_64-linux-gnu/libc_nonshared.a AS_NEEDED($old/lib/x86_64-linux-gnu/ld-2.31.so))" > "$old/link/libc.so"
  touch "$old/ready"
fi
# With -B its own first lines come along (Scrt1.o): those of a newer one would leave out what an old one has to be told.
RUSTFLAGS="-C link-arg=-B$old/usr/lib/x86_64-linux-gnu -L native=$old/link" cargo build --release --locked -j "$jobs" --target x86_64-unknown-linux-gnu
cp "$target/x86_64-unknown-linux-gnu/release/scarlet-voice" "$out/scarlet-voice-linux-x86_64"
needs=$(objdump -T "$out/scarlet-voice-linux-x86_64" | grep -o 'GLIBC_[0-9.]*' | sort -Vu | tail -1)
echo "Linux: needs $needs, $(readelf -d "$out/scarlet-voice-linux-x86_64" | sed -n 's/.*NEEDED.*\[\(.*\)\]/\1/p' | paste -sd' ')"

cargo build --release --locked -j "$jobs" --target x86_64-pc-windows-gnu
cp "$target/x86_64-pc-windows-gnu/release/scarlet-voice.exe" "$out/scarlet-voice-windows-x86_64.exe"
echo "Windows: needs $(x86_64-w64-mingw32-objdump -p "$out/scarlet-voice-windows-x86_64.exe" | sed -n 's/.*DLL Name: //p' | paste -sd' ')"

for f in "$out"/scarlet-voice-{linux-x86_64,windows-x86_64.exe}; do
  echo "$(basename "$f"): $(stat -c %s "$f") bytes, $(gzip -9nc "$f" | wc -c) packed"
done
