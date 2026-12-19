# Doodle Linux 2.0

A 64-bit (`x86_64`) Linux distribution built from the ground up on a Debian Bookworm base. It combines a lightweight, frosted-glass XFCE desktop with a direct OEM installer, Vulkan 3D graphics, PipeWire audio, and a built-in container hub for running Arch, Ubuntu, or Linux Mint toolchains side by side.

Built and maintained by **Lakshya Bhushan**.

---

## Why I Built This

Most minimal distros strip out hardware firmware, audio routing, and compiler toolchains to keep ISO sizes down, forcing you to spend hours configuring a fresh install before getting any actual work done. Heavyweight distros go the opposite direction—shipping with sluggish software centers, snap daemons, and background clutter.

Doodle Linux 2.0 is my take on a balanced daily driver:
- **Zero-clutter first boot:** The live ISO skips live-user login screens and boots directly into a full-screen Calamares setup wizard, then automatically reboots into your newly created account.
- **Sane hardware defaults:** Mesa Vulkan drivers, `gamemode`, Bluetooth, and PipeWire (`wireplumber`) work immediately without manual config edits.
- **Multi-distro flexibility:** Instead of locking you into one package manager, `doodle-hub` wraps Distrobox and Flatpak so you can spin up an Arch (`pacman`) or Ubuntu environment whenever you need newer packages.

---

## What's Inside

- **Base & Kernel:** Debian 12 (Bookworm) `x86_64` with `systemd`, `glibc`, and UEFI + Legacy BIOS GRUB support.
- **Desktop & Compositor:** XFCE4 paired with Picom (`xrender` backend, rounded corners, translucent panels/terminals), custom dark slate frosted-glass artwork, and a custom Plymouth charging Thunderbolt boot splash.
- **Audio & 3D Graphics:** PipeWire, WirePlumber, `pipewire-pulse`, Mesa Vulkan/OpenGL drivers, and `gamemode`.
- **Developer Toolchain:** Python 3, GCC/G++, Node.js, Rust (`rustc` & `cargo`), OpenJDK, Go, Git, Geany IDE, and Python IDLE.
- **Everyday Apps & Utilities:** Firefox ESR, LibreOffice (Writer, Calc, Impress), Thunar, GParted, Timeshift, and Synaptic.
- **Doodle Distro & App Hub (`doodle-hub`):** Quick launcher for Arch Linux, Ubuntu 24.04, Linux Mint Cinnamon, Debian Sid, Steam, Lutris, Blender, OBS Studio, and VS Code.

---

## Hardware Requirements

- **CPU:** Any 64-bit Intel or AMD processor (`x86_64`)
- **RAM:** 2 GB minimum (4 GB+ recommended)
- **Storage:** 15 GB minimum (30 GB+ SSD recommended)
- **Graphics:** VESA/GOP compatible display (Vulkan 1.2+ GPU recommended for 3D/gaming)

---

## Installation

### 1. Download & Verify

Grab `doodle-linux-2.0.iso` and `doodle-linux-2.0.iso.sha256` from the [Releases](../../releases) page and verify the checksum:

```bash
sha256sum -c doodle-linux-2.0.iso.sha256
```

### 2. Flash to a USB Drive

Write the ISO to an 8 GB+ USB stick using [BalenaEtcher](https://balena.io "BalenaEtcher"), [Rufus](https://rufus.ie "Rufus"), or `dd`:

```bash
sudo dd if=doodle-linux-2.0.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

*(Double-check `/dev/sdX` with `lsblk` before running `dd` so you don't overwrite the wrong drive.)*

### 3. Boot & Set Up

1. Boot from the USB drive using your motherboard's boot menu (`F12`, `F2`, `Esc`, or `Del`).
2. Follow the setup wizard to configure your language, timezone, keyboard layout, disk partitions, and user account.
3. Once installation finishes, the system restarts automatically into your new login screen.

---

## Testing Locally with QEMU

If you want to try the ISO in a VM before flashing it to hardware:

```bash
qemu-img create -f qcow2 doodle-disk.qcow2 30G

qemu-system-x86_64 \
    -m 4G \
    -smp 4 \
    -vga std \
    -hda doodle-disk.qcow2 \
    -cdrom doodle-linux-2.0.iso \
    -boot once=d \
    -nic user,model=virtio-net-pci
```

---

## Building from Source

The build pipeline runs inside a privileged Debian Bookworm container (`linux/amd64`):

```bash
docker run --rm --privileged --platform linux/amd64 \
    -v "\$(pwd)":/build \
    debian:bookworm \
    bash -c "/build/01-build-base.sh && /build/02-plymouth-theme.sh && /build/03-doodle-hub.sh && /build/04-pack-iso.sh"
```

---

## License

Copyright (c) 2026 Lakshya Bhushan. Distributed under the [MIT License](LICENSE).
