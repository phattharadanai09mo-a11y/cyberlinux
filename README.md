# CyberLinux (Kali-based distro for Android)

1. Create a GitHub repo, upload these files, replace YOURUSER in `cyberlinux`.
2. Actions -> build-cyberlinux -> Run workflow (profile: large).
3. Download CyberLinux.apk from Releases, install it, open it.
4. In the terminal: `curl -LO <release url>/cyberlinux && bash cyberlinux`
   (first run downloads the rootfs, then drops you into CyberLinux).
Inside: `apt update && apt install <anything>`.

Notes: APK is a build of the open-source Termux app (package com.termux, sideload only).
No root = no Wi-Fi monitor mode / raw kernel features. Check tool count: dpkg -l | grep -c ^ii
