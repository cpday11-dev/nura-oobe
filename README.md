# Nura OOBE

Custom touch-first Out-Of-Box Experience (OOBE) for **Nura Duranium** on **Coolpad CPDAY11 (`MT6789`)**, built with Qt6 Quick and full Chinese (简体中文 / 繁體中文) & English support.

## Features

- **Native Chinese & English UI** (`zh_CN` / `zh_TW` / `en_US`) with live instant switching and automatic Plasma Mobile `plasma-localerc` + `/etc/locale.conf` + timezone setup.
- **Built-in Touch Keyboard** (`TouchKeyboard.qml`) with QWERTY, Shift, Numbers/Symbols, and username-friendly layout — works directly on Qt6 `eglfs` / `linuxfb` without external virtual keyboard daemons, plus physical USB keyboard support.
- **Safe-area aware layout** tailored for `720×1158` rounded-corner + top punch-hole displays.
- **Account & Rootless Container Provisioning**: creates the primary user (`audio,input,netdev,plugdev,video,wheel,render,kvm`) and pre-populates `/etc/subuid` & `/etc/subgid` for rootless Podman/Distrobox (`Nura Tricks`).
- **Optional LUKS2 Boot Passphrase**: securely enrolls a custom boot passphrase via `systemd-cryptenroll` (`LoadCredential`, never passing secrets on command lines) or skips for auto-unlock.
- **Container China Mirror Preference**: configures the initial Tsinghua TUNA APT mirror preference for `Nura Tricks` containers.

## Building & Testing

```bash
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build
python3 test_nura_oobe.py
./build/nura-oobe --preview
```
