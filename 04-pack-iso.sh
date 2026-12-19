#!/bin/bash
set -e

WORK_DIR="/tmp/doodle-work"
ISO_DIR="/tmp/doodle-iso"
ROOTFS="$WORK_DIR/rootfs"

mkdir -p "$ROOTFS/usr/share/doodle" "$ROOTFS/home/lakshya/.config/picom" \
         "$ROOTFS/home/lakshya/.config/xfce4/xfconf/xfce-perchannel-xml" \
         "$ROOTFS/home/lakshya/.config/autostart"

cat << 'SVG' > "$ROOTFS/usr/share/doodle/thunderbolt-logo.svg"
<svg xmlns="http://w3.org" viewBox="0 0 256 256" width="256" height="256">
  <polygon points="148,14 48,142 122,142 96,242 208,110 132,110"
           fill="#FFD60A" stroke="#0A0A0A" stroke-width="14" stroke-linejoin="round"/>
</svg>
SVG

cat << 'WALL' > "$ROOTFS/usr/share/doodle/wallpaper.svg"
<svg xmlns="http://w3.org" viewBox="0 0 1920 1080" width="1920" height="1080">
  <defs>
    <radialGradient id="bg" cx="50%" cy="45%" r="70%">
      <stop offset="0%" stop-color="#1E293B"/>
      <stop offset="55%" stop-color="#0F172A"/>
      <stop offset="100%" stop-color="#060913"/>
    </radialGradient>
    <linearGradient id="glass" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#FFFFFF" stop-opacity="0.12"/>
      <stop offset="100%" stop-color="#FFFFFF" stop-opacity="0.03"/>
    </linearGradient>
  </defs>
  <rect width="1920" height="1080" fill="url(#bg)"/>
  <rect x="650" y="300" width="620" height="470" rx="36" fill="url(#glass)" stroke="#FFFFFF" stroke-opacity="0.20" stroke-width="2"/>
  <g transform="translate(832, 355)">
    <polygon points="148,14 48,142 122,142 96,242 208,110 132,110"
             fill="#FFD60A" stroke="#0A0A0A" stroke-width="14" stroke-linejoin="round"/>
  </g>
  <text x="960" y="670" font-family="DejaVu Sans, sans-serif" font-size="38" font-weight="bold"
        fill="#F8FAFC" text-anchor="middle" letter-spacing="4">DOODLE LINUX 2.0</text>
  <text x="960" y="718" font-family="DejaVu Sans, sans-serif" font-size="19"
        fill="#FFD60A" text-anchor="middle" letter-spacing="2">WRITTEN BY LAKSHYA BHUSHAN</text>
</svg>
WALL

python3 - << 'PY_SFX'
import wave, struct, math, random

sr = 44100
dur = 1.4
samples = []
for i in range(int(sr * dur)):
    t = i / sr
    env = math.sin(min(1.0, t / 0.15) * math.pi / 2) * math.exp(-2.2 * max(0.0, t - 0.35))
    freq1 = 220.0 * (1.0 + 0.5 * min(1.0, t * 1.5))
    freq2 = freq1 * 1.498
    freq3 = freq1 * 2.0
    tone = 0.4 * math.sin(2 * math.pi * freq1 * t) + 0.3 * math.sin(2 * math.pi * freq2 * t) + 0.2 * math.sin(2 * math.pi * freq3 * t)
    crackle = (random.uniform(-1, 1) * 0.25 * math.exp(-12.0 * t)) if t < 0.35 else 0.0
    val = int(max(-1.0, min(1.0, (tone + crackle) * env * 0.8)) * 32767)
    samples.append(struct.pack('<h', val))

with wave.open('/tmp/doodle-work/rootfs/usr/share/doodle/startup.wav', 'w') as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(sr)
    w.writeframes(b''.join(samples))
PY_SFX

cat << 'LDM' > "$ROOTFS/etc/lightdm/lightdm-gtk-greeter.conf"
[greeter]
background=/usr/share/doodle/wallpaper.svg
theme-name=Arc-Dark
icon-theme-name=Papirus-Dark
font-name=DejaVu Sans 11
default-user-image=/usr/share/doodle/thunderbolt-logo.svg
LDM

cat << 'PICOM' > "$ROOTFS/home/lakshya/.config/picom/picom.conf"
backend = "glx";
vsync = true;
corner-radius = 12;

blur: {
  method = "dual_kawase";
  strength = 7;
  background = true;
  background-frame = true;
}

opacity-rule = [
  "86:class_g = 'Xfce4-terminal'",
  "90:class_g = 'Thunar'",
  "88:class_g = 'Xfce4-panel'",
  "92:class_g = 'Zenity'"
];

shadow = true;
shadow-radius = 16;
shadow-opacity = 0.45;
PICOM

cat << 'XFWM' > "$ROOTFS/home/lakshya/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml"
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="theme" type="string" value="Arc-Dark"/>
    <property name="use_compositing" type="bool" value="false"/>
  </property>
</channel>
XFWM

cat << 'AUTO1' > "$ROOTFS/home/lakshya/.config/autostart/picom.desktop"
[Desktop Entry]
Type=Application
Name=Doodle Frosted Glass Compositor
Exec=picom --config /home/lakshya/.config/picom/picom.conf -b
OnlyShowIn=XFCE;
AUTO1

cat << 'AUTO2' > "$ROOTFS/home/lakshya/.config/autostart/doodle-hub.desktop"
[Desktop Entry]
Type=Application
Name=Doodle Hub Welcome
Exec=/usr/local/bin/doodle-hub
OnlyShowIn=XFCE;
AUTO2

cat << 'AUTO3' > "$ROOTFS/home/lakshya/.config/autostart/doodle-sfx.desktop"
[Desktop Entry]
Type=Application
Name=Doodle Thunderbolt Startup Chime
Exec=aplay /usr/share/doodle/startup.wav
OnlyShowIn=XFCE;
AUTO3

chroot "$ROOTFS" chown -R lakshya:lakshya /home/lakshya

umount -lf "$ROOTFS/dev/pts" || true
umount -lf "$ROOTFS/dev" || true
umount -lf "$ROOTFS/proc" || true
umount -lf "$ROOTFS/sys" || true

mkdir -p "$ISO_DIR/live" "$ISO_DIR/boot/grub"
cp "$ROOTFS"/boot/vmlinuz-* "$ISO_DIR/live/vmlinuz"
cp "$ROOTFS"/boot/initrd.img-* "$ISO_DIR/live/initrd.img"

mksquashfs "$ROOTFS" "$ISO_DIR/live/filesystem.squashfs" -comp zstd

cat << 'GRUB' > "$ISO_DIR/boot/grub/grub.cfg"
insmod all_video
insmod efi_gop
insmod efi_uga
set gfxpayload=keep
set timeout=3
set default=0

menuentry "Doodle Linux 2.0 (Frosted Glass Thunderbolt Edition)" {
    linux /live/vmlinuz boot=live components quiet splash
    initrd /live/initrd.img
}

menuentry "Doodle Linux 2.0 (Safe Graphics Mode)" {
    linux /live/vmlinuz boot=live components nomodeset
    initrd /live/initrd.img
}
GRUB

grub-mkrescue -o /build/doodle-linux-2.0.iso "$ISO_DIR"
sha256sum /build/doodle-linux-2.0.iso > /build/doodle-linux-2.0.iso.sha256
echo "PUBLISH READY! ISO & SHA256 saved in ~/doodle-linux-2/"
