#!/usr/bin/env bash
# Sets up a fresh Ubuntu 24.04 x86-64 machine: Blood, Clang, wgpu-native, a software GPU, a pretend screen and the references.
# Safe to run again. Prints the `export PATH` line to use.
set -euo pipefail

BLOOD=0.0.26
BLOOD_SHA=48d8559540831112ae35d5699db990eec5176566eee8e3ac29505fd34e62c1e6
BLOOD_COMMIT=5e39bf1df33b6f948a10ad29dc8060682bf0233d
WGPU=v29.0.1.1
WGPU_SHA=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a

home="$HOME/.local/blood-$BLOOD"
bin="$HOME/.local/scarlet-bin"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
root=""
if [ "$(id -u)" != 0 ]; then root=sudo; fi

need() { dpkg -s "$1" >/dev/null 2>&1 || echo "$1"; }
missing=""
for p in clang-19 lld-19 llvm-19 libwayland-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev libxkbcommon-dev \
    libxkbcommon-x11-dev libxcb1-dev libxcb-randr0-dev mesa-vulkan-drivers libvulkan1 xvfb xdotool imagemagick \
    fonts-noto-core fonts-noto-color-emoji unzip pkg-config curl git; do
    missing="$missing $(need "$p")"
done
if [ -n "${missing// /}" ]; then
    $root apt-get update -qq
    # shellcheck disable=SC2086
    DEBIAN_FRONTEND=noninteractive $root apt-get install -y -qq --no-install-recommends $missing >/dev/null
fi

if [ ! -x "$home/blood" ]; then
    f="blood-$BLOOD-linux-x86_64.tar.gz"
    curl -fsSL -o "$tmp/$f" "https://github.com/anomalyco/blood/releases/download/v$BLOOD/$f"
    echo "$BLOOD_SHA  $tmp/$f" | sha256sum -c - >/dev/null
    mkdir -p "$tmp/blood"
    tar -xzf "$tmp/$f" -C "$tmp/blood"
    mkdir -p "$(dirname "$home")"
    mv "$tmp/blood" "$home"
fi

if [ ! -f /usr/local/lib/libwgpu_native.so ]; then
    curl -fsSL -o "$tmp/wgpu.zip" "https://github.com/gfx-rs/wgpu-native/releases/download/$WGPU/wgpu-linux-x86_64-release.zip"
    echo "$WGPU_SHA  $tmp/wgpu.zip" | sha256sum -c - >/dev/null
    unzip -q "$tmp/wgpu.zip" -d "$tmp/wgpu"
    $root mkdir -p /usr/local/include/webgpu
    $root cp "$tmp"/wgpu/include/webgpu/*.h /usr/local/include/webgpu/
    $root cp "$tmp/wgpu/lib/libwgpu_native.so" /usr/local/lib/
    $root ldconfig
fi

# Blood looks for a program called `clang`; Ubuntu's own is 18, and `ui` needs 19.
mkdir -p "$bin"
for t in clang clang++ lld ld.lld llc llvm-ar; do
    if [ -x "/usr/bin/$t-19" ]; then ln -sf "/usr/bin/$t-19" "$bin/$t"; fi
done

mkdir -p "$HOME/refs"
if [ ! -d "$HOME/refs/blood" ]; then
    git -c advice.detachedHead=false clone -q --depth 1 --branch "v$BLOOD" https://github.com/anomalyco/blood.git "$HOME/refs/blood"
fi
if [ "$(git -C "$HOME/refs/blood" rev-parse HEAD)" != "$BLOOD_COMMIT" ]; then echo "~/refs/blood is not at v$BLOOD" >&2; exit 1; fi
if [ ! -d "$HOME/refs/bloodify" ]; then git clone -q --depth 1 https://github.com/awesamarth/bloodify.git "$HOME/refs/bloodify"; fi

echo "Ready. Now run:"
echo "export PATH=\"$bin:$home:\$PATH\""
