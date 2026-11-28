#!/usr/bin/env bash
# Build the CyberLinux rootfs (Kali-based, arm64) -> cyberlinux-arm64.tar.xz
# Needs: mmdebstrap, qemu-user-static, binfmt-support, curl  (run on a Linux PC or CI)
# PROFILE: core (small) | large (~ many tools) | everything (huge, 20GB+ disk)
set -euo pipefail

NAME="${NAME:-CyberLinux}"
ARCH="${ARCH:-arm64}"
SUITE="${SUITE:-kali-rolling}"
PROFILE="${PROFILE:-large}"
MIRROR="${MIRROR:-http://http.kali.org/kali}"
OUT="${OUT:-cyberlinux-${ARCH}.tar.xz}"

curl -fsSL https://archive.kali.org/archive-keyring.gpg -o /tmp/kali.gpg

BASE="ca-certificates,locales,sudo,nano,vim,curl,wget,git,openssh-client,net-tools,iproute2,procps,\
build-essential,python3,python3-pip,golang,nodejs,npm,ruby,perl,php-cli,default-jdk-headless,\
tmux,htop,zip,unzip,xz-utils,gnupg,kali-archive-keyring"

case "$PROFILE" in
  core)       META="" ;;
  large)      META="kali-linux-headless,kali-tools-top10,kali-tools-web,kali-tools-passwords,kali-tools-information-gathering,kali-tools-vulnerability,kali-tools-forensics,kali-tools-reverse-engineering,kali-tools-sniffing-spoofing,kali-tools-wireless" ;;
  everything) META="kali-linux-everything" ;;
  *) echo "unknown PROFILE"; exit 1 ;;
esac
INCLUDE="$BASE${META:+,$META}"

mmdebstrap --arch="$ARCH" --variant=minbase \
  --keyring=/tmp/kali.gpg \
  --include="$INCLUDE" \
  --customize-hook='
    echo "nameserver 1.1.1.1" > "$1/etc/resolv.conf"
    echo "'"$NAME"'" > "$1/etc/hostname"
    sed -i "s/^PRETTY_NAME=.*/PRETTY_NAME=\"'"$NAME"'\"/; s/^NAME=.*/NAME=\"'"$NAME"'\"/" "$1/etc/os-release"
    printf "Welcome to '"$NAME"'\nPackages: \$(dpkg -l | grep -c ^ii)\n" > "$1/etc/motd"
    echo "en_US.UTF-8 UTF-8" > "$1/etc/locale.gen"; chroot "$1" locale-gen || true
    chroot "$1" apt-get clean; rm -rf "$1"/var/lib/apt/lists/*
  ' \
  "$SUITE" - "$MIRROR" | xz -T0 -6 > "$OUT"

ls -lh "$OUT"
