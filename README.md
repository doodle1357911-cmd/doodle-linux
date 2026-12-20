# Doodle Linux 2.3

A 64-bit (`x86_64`) Linux workstation distribution built on a Debian 12 (Bookworm) core, combining a fast, unbloated upstream XFCE4 desktop with a direct OEM setup wizard, full OpenGL/Vulkan 3D graphics, PipeWire audio, and pre-installed game development, 3D rendering, and software engineering toolchains.

Built and maintained by **Lakshya Bhushan**.

---

## Overview

Minimal distributions typically boot into bare environments that require hours of manual package, firmware, and driver configuration before getting real work done, while mainstream distributions ship with heavy background services and telemetry. Doodle Linux 2.3 sits in the middle: a clean, responsive native XFCE4 desktop that boots straight into a graphical setup wizard on first launch and comes ready for software development, 3D modeling, and game creation out of the box.

### What's Inside

- **Direct OEM Setup Wizard:** Live boot skips live-user login screens and launches directly into a full-screen Calamares installer with zero pre-made user accounts, handling GPT/ext4 partitioning, UEFI/BIOS GRUB installation, and automatic post-install reboot.
- **Native XFCE4 Desktop & Custom Shell:** Fast, responsive upstream XFCE4 environment paired with custom Doodle wallpapers, a Plymouth charging Thunderbolt boot splash, and a custom terminal prompt (`⚡ user@doodle ❯`) with a live ASCII Thunderbolt hardware dashboard.
- **3D Graphics, Game Engines & Audio:** Pre-configured with **Godot Engine**, **Blender 3D**, **GIMP**, **Kdenlive**, **OBS Studio**, **Mesa Vulkan 1.3**, **OpenGL 3.3+**, **MangoHud**, **GameMode**, and low-latency **PipeWire + WirePlumber** audio.
- **Software Development & Office Suite:** Python 3, GCC/G++, Node.js, Rust (`rustc` & `cargo`), OpenJDK, Go, Git, Geany IDE, Python IDLE, Firefox ESR, and LibreOffice (Writer, Calc, Impress).
- **Hardware & System Defaults:** Includes `non-free-firmware` Wi-Fi drivers (Intel, Realtek, Atheros), Intel/AMD CPU microcode, `zram` compressed RAM swap, `irqbalance`, `UFW` firewall, Synaptic, GNOME Software (with Flatpak/Flathub), GParted, and Timeshift.

---

## Hardware Requirements

- **CPU:** 64-bit Intel or AMD processor (`x86_64`)
- **RAM:** 4 GB minimum (8 GB+ recommended for Blender and 3D game projects)
- **Storage:** 20 GB minimum (30 GB+ SSD/NVMe recommended)
- **Graphics:** OpenGL 3.3+ / Vulkan 1.2+ capable GPU (Intel, AMD, or NVIDIA)

---

## Installation

### 1. Download & Verify

Download `doodle-linux-2.3.iso` and `doodle-linux-2.3.iso.sha256` from the [Releases](../../releases) page and verify the checksum:

```bash
sha256sum -c doodle-linux-2.3.iso.sha256
```

### 2. Write to USB Drive

Flash the ISO to an 8 GB or larger USB drive using [BalenaEtcher](https://balena.io "BalenaEtcher"), [Rufus](https://rufus.ie "Rufus"), or `dd`:

```bash
sudo dd if=doodle-linux-2.3.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

*(Verify `/dev/sdX` with `lsblk` before running `dd`.)*

### 3. Boot & Set Up

1. Boot from the USB drive via your firmware boot menu (`F12`, `F2`, `Esc`, or `Del`).
2. Complete the on-screen Setup Wizard (Language, Timezone, Keyboard, Disk Partitioning, and User Account).
3. Once installation completes, the machine restarts automatically into your new desktop.

---

## Testing in QEMU

To test the ISO on `x86_64` or Apple Silicon (`ARM64`) hosts:

```bash
qemu-img create -f qcow2 doodle-disk-2.3.qcow2 30G

qemu-system-x86_64 \
    -accel tcg,thread=multi \
    -cpu Skylake-Client \
    -m 4G \
    -smp 4 \
    -device virtio-vga,xres=1440,yres=900 \
    -display cocoa,zoom-to-fit=on \
    -drive file=doodle-disk-2.3.qcow2,if=virtio \
    -cdrom doodle-linux-2.3.iso \
    -boot once=d \
    -nic user,model=virtio-net-pci
```

---

## Building

The workstation image is built inside a privileged Debian Bookworm (`linux/amd64`) container using `build-doodle-2.3.sh`:

```bash
docker run --rm --privileged --platform linux/amd64 \
    -v "\$(pwd)":/build \
    debian:bookworm \
    bash /build/build-doodle-2.3.sh
```

---

## License

Copyright (c) 2026 Lakshya Bhushan. Distributed under the [MIT License](LICENSE).
