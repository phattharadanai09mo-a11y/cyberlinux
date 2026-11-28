#!/usr/bin/env bash
# Build the CyberLinux rootfs (Kali-based, arm64) -> cyberlinux-arm64.tar.xz
set -euo pipefail

NAME="${NAME:-CyberLinux}"
ARCH="${ARCH:-arm64}"
SUITE="${SUITE:-kali-rolling}"
PROFILE="${PROFILE:-large}"
MIRROR="${MIRROR:-http://http.kali.org/kali}"
OUT="${OUT:-cyberlinux-${ARCH}.tar.xz}"

curl -fsSL https://archive.kali.org/archive-keyring.gpg -o /tmp/kali.gpg

BASE="ca-certificates,locales,sudo,nano,curl,wget,git,iproute2,procps,xz-utils,gnupg,kali-archive-keyring"

CORE="build-essential python3 python3-pip golang ruby perl php-cli default-jdk-headless nodejs npm vim net-tools openssh-client tmux htop zip unzip"
TOOLS="kali-linux-headless kali-tools-top10 kali-tools-web kali-tools-passwords kali-tools-information-gathering kali-tools-vulnerability kali-tools-forensics kali-tools-reverse-engineering kali-tools-sniffing-spoofing kali-tools-wireless"

case "$PROFILE" in
  core)       PKGS="$CORE" ;;
  large)      PKGS="$CORE $TOOLS" ;;
  everything) PKGS="$CORE kali-linux-everything" ;;
  *) echo "unknown PROFILE"; exit 1 ;;
esac
export NAME PKGS

rm -f /tmp/cl-failed.log
cat > /tmp/cl-hook.sh <<'EOF'
#!/bin/bash
ROOT="$1"
export DEBIAN_FRONTEND=noninteractive
echo "nameserver 1.1.1.1" > "$ROOT/etc/resolv.conf"
echo "$NAME" > "$ROOT/etc/hostname"
chroot "$ROOT" apt-get update || true
for p in $PKGS; do
  echo "=== installing $p"
  if ! chroot "$ROOT" apt-get install -y --no-install-recommends "$p"; then
    echo "$p" >> /tmp/cl-failed.log
    chroot "$ROOT" dpkg --configure -a || true
  fi
done
sed -i "s/^PRETTY_NAME=.*/PRETTY_NAME=\"$NAME\"/; s/^NAME=.*/NAME=\"$NAME\"/" "$ROOT/etc/os-release" || true
echo "en_US.UTF-8 UTF-8" > "$ROOT/etc/locale.gen"
chroot "$ROOT" locale-gen || true
COUNT=$(chroot "$ROOT" sh -c 'dpkg -l | grep -c ^ii' || true)
printf "Welcome to %s\nInstalled packages: %s\n" "$NAME" "$COUNT" > "$ROOT/etc/motd"
echo "PACKAGES INSTALLED: $COUNT"
chroot "$ROOT" apt-get clean || true
rm -rf "$ROOT"/var/lib/apt/lists/*
EOF

mmdebstrap --arch="$ARCH" --variant=minbase \
  --keyring=/tmp/kali.gpg \
  --include="$BASE" \
  --customize-hook='bash /tmp/cl-hook.sh "$1"' \
  "$SUITE" - "$MIRROR" | xz -T0 -6 > "$OUT"

echo "FAILED PACKAGES:"; cat /tmp/cl-failed.log 2>/dev/null || echo "none"
ls -lh "$OUT"
