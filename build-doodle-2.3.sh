#!/bin/bash
set -e

apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y \
    squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin grub-common mtools

rm -rf /tmp/mnt /tmp/work /tmp/iso
mkdir -p /tmp/mnt /tmp/work/rootfs /tmp/iso

SRC_ISO="/build/doodle-linux-2.2.iso"
[ -f "$SRC_ISO" ] || SRC_ISO="/build/doodle-linux-2.1.iso"
[ -f "$SRC_ISO" ] || SRC_ISO="/build/doodle-linux-2.0.iso"
mount -o loop "$SRC_ISO" /tmp/mnt
cp -a /tmp/mnt/. /tmp/iso/
umount /tmp/mnt

unsquashfs -f -d /tmp/work/rootfs /tmp/iso/live/filesystem.squashfs
rm -f /tmp/iso/live/filesystem.squashfs

ROOTFS="/tmp/work/rootfs"
mount --bind /dev "$ROOTFS/dev"
mount --bind /dev/pts "$ROOTFS/dev/pts"
mount -t proc proc "$ROOTFS/proc"
mount -t sysfs sysfs "$ROOTFS/sys"

# 1. Install complete OpenGL, GLU, Vulkan, X11 rendering libs (fixes Godot & Blender) + stock XFCE4 & Synaptic
chroot "$ROOTFS" apt-get update
chroot "$ROOTFS" env DEBIAN_FRONTEND=noninteractive apt-get install -y \
    xfce4 xfce4-goodies lightdm lightdm-gtk-greeter \
    synaptic gnome-software gnome-software-plugin-flatpak \
    libglu1-mesa libgl1-mesa-dri libgl1-mesa-glx mesa-vulkan-drivers mesa-utils vulkan-tools \
    libxi6 libxrender1 libxrandr2 libxcursor1 libxinerama1 libxkbcommon0 libasound2 libpulse0 \
    godot3 blender gimp kdenlive obs-studio

# 2. Completely remove Doodle Hub & custom GUI/cursor/theme overrides
rm -f "$ROOTFS/usr/local/bin/doodle-hub" \
      "$ROOTFS/usr/share/applications/doodle-hub.desktop" \
      "$ROOTFS/usr/local/bin/doodle-trust-desktop" \
      "$ROOTFS/etc/skel/.config/autostart/doodle-trust-desktop.desktop" \
      "$ROOTFS/etc/skel/.config/autostart/picom.desktop" \
      "$ROOTFS/etc/gtk-3.0/settings.ini" \
      "$ROOTFS/etc/environment"

rm -rf "$ROOTFS/etc/skel/.config/xfce4" \
       "$ROOTFS/etc/skel/.config/gtk-3.0" \
       "$ROOTFS/etc/skel/.config/picom" \
       "$ROOTFS/etc/skel/Desktop" \
       "$ROOTFS/usr/share/icons/Doodle-Thunder-Cursor" \
       "$ROOTFS/usr/share/themes/Doodle-Frosted-Dark" \
       "$ROOTFS/usr/share/themes/Doodle-Retro-Thunder"

# Unhide stock Synaptic & GNOME Software in Applications Menu
for desk in synaptic.desktop org.gnome.Software.desktop; do
    if [ -f "$ROOTFS/usr/share/applications/$desk" ]; then
        sed -i '/NoDisplay=/d' "$ROOTFS/usr/share/applications/$desk"
    fi
done

# Guarantee zero pre-made users exist before Setup Wizard
chroot "$ROOTFS" userdel -rf lakshya 2>/dev/null || true
rm -rf "$ROOTFS/home/lakshya"

# 3. Configure clean OpenGL 3.3+ & Vulkan rendering environment so Godot & Blender always run
cat << 'ENV_3D' > "$ROOTFS/etc/environment"
MESA_GL_VERSION_OVERRIDE=3.3
MESA_GLSL_VERSION_OVERRIDE=330
ENV_3D

# 4. Restore pure stock LightDM & XFCE4 defaults (with Doodle Wallpaper only)
cat << 'LDM_STOCK' > "$ROOTFS/etc/lightdm/lightdm-gtk-greeter.conf"
[greeter]
background=/usr/share/doodle/wallpaper-login.png
theme-name=Adwaita-dark
icon-theme-name=Papirus-Dark
font-name=Sans 10
LDM_STOCK

mkdir -p "$ROOTFS/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml"
cat << 'XDESK_STOCK' > "$ROOTFS/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml"
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-desktop" version="1.0">
  <property name="backdrop" type="empty">
    <property name="screen0" type="empty">
      <property name="monitor0" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0"/>
          <property name="image-style" type="int" value="5"/>
          <property name="last-image" type="string" value="/usr/share/doodle/wallpaper-desktop.png"/>
        </property>
      </property>
      <property name="monitorVirtual-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0"/>
          <property name="image-style" type="int" value="5"/>
          <property name="last-image" type="string" value="/usr/share/doodle/wallpaper-desktop.png"/>
        </property>
      </property>
    </property>
  </property>
</channel>
XDESK_STOCK

# 5. Doodle Linux Shell Banner (Thunderbolt ASCII Logo) & Clean Custom Prompt
cat << 'BANNER_PY' > "$ROOTFS/usr/local/bin/doodle-shell-banner"
#!/usr/bin/env python3
import platform, shutil

GOLD = "\033[1;33m"
WHITE = "\033[1;37m"
GRAY = "\033[0;37m"
RESET = "\033[0m"

bolt = [
    f"      {GOLD}       /###{RESET}",
    f"      {GOLD}      /###/{RESET}",
    f"      {GOLD}     /###/ {RESET}",
    f"      {GOLD}    /###/_______{RESET}",
    f"      {GOLD}   /############/{RESET}",
    f"      {GOLD}   /######/-----'{RESET}",
    f"      {GOLD}     /###/{RESET}",
    f"      {GOLD}    /###/{RESET}",
    f"      {GOLD}   /##/{RESET}",
]

def get_mem():
    try:
        with open("/proc/meminfo") as f:
            lines = {l.split(":")[0]: int(l.split()[1]) for l in f if ":" in l}
        total = lines["MemTotal"] // 1024
        avail = lines["MemAvailable"] // 1024
        return f"{total - avail} MiB / {total} MiB"
    except Exception:
        return "N/A"

disk = shutil.disk_usage("/")
disk_str = f"{disk.used // (1024**3)} GB / {disk.total // (1024**3)} GB"

info = [
    f"{GOLD}⚡ DOODLE LINUX 2.3{RESET} {GRAY}(Workstation Edition){RESET}",
    f"{GRAY}----------------------------------------------{RESET}",
    f"{WHITE}Author:{RESET}     Lakshya Bhushan",
    f"{WHITE}Kernel:{RESET}     {platform.release()}",
    f"{WHITE}Desktop:{RESET}    XFCE4 (Native Upstream)",
    f"{WHITE}Graphics:{RESET}   OpenGL 3.3+ / Mesa Vulkan 1.3",
    f"{WHITE}Memory:{RESET}     {get_mem()}",
    f"{WHITE}Storage:{RESET}    {disk_str}",
]

print("")
for i in range(max(len(bolt), len(info))):
    b_line = bolt[i] if i < len(bolt) else " " * 24
    i_line = info[i] if i < len(info) else ""
    print(f"{b_line:<30}  {i_line}")
print("")
BANNER_PY
chmod +x "$ROOTFS/usr/local/bin/doodle-shell-banner"

cat << 'SKEL_BRC' > "$ROOTFS/etc/skel/.bashrc"
case $- in *i*) ;; *) return;; esac
HISTCONTROL=ignoreboth
shopt -s histappend
HISTSIZE=2000
HISTFILESIZE=4000
shopt -s checkwinsize
if [ -x /usr/bin/dircolors ]; then
    eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    alias grep='grep --color=auto'
fi
if [ -z "$DOODLE_BANNER_SHOWN" ]; then
    export DOODLE_BANNER_SHOWN=1
    /usr/local/bin/doodle-shell-banner 2>/dev/null || true
fi
export PS1='\[\033[1;33m\]⚡ \[\033[1;37m\]\u@doodle \[\033[1;36m\]\w \[\033[1;33m\]❯\[\033[0m\] '
alias sysinfo='/usr/local/bin/doodle-shell-banner'
alias cls='clear && /usr/local/bin/doodle-shell-banner'
SKEL_BRC
cp "$ROOTFS/etc/skel/.bashrc" "$ROOTFS/root/.bashrc"

# 6. Official OS Identity (Doodle Linux 2.3)
cat << 'OSREL' > "$ROOTFS/etc/os-release"
PRETTY_NAME="Doodle Linux 2.3 (Workstation Edition)"
NAME="Doodle Linux"
VERSION_ID="2.3"
VERSION="2.3"
ID=doodle
ID_LIKE=debian
HOME_URL="https://github.com"
OSREL

printf "Doodle Linux 2.3 \\n \\l\n\n" > "$ROOTFS/etc/issue"
echo "doodle-pc" > "$ROOTFS/etc/hostname"
sed -i 's/Doodle Linux 2\../Doodle Linux 2.3/g' /tmp/iso/boot/grub/grub.cfg

chroot "$ROOTFS" apt-get clean
rm -rf "$ROOTFS/var/lib/apt/lists/*"

umount -lf "$ROOTFS/dev/pts" || true
umount -lf "$ROOTFS/dev" || true
umount -lf "$ROOTFS/proc" || true
umount -lf "$ROOTFS/sys" || true

mksquashfs "$ROOTFS" /tmp/iso/live/filesystem.squashfs -comp zstd
grub-mkrescue -o /build/doodle-linux-2.3.iso /tmp/iso
sha256sum /build/doodle-linux-2.3.iso > /build/doodle-linux-2.3.iso.sha256
echo "DOODLE LINUX 2.3 (NATIVE XFCE WORKSTATION) READY! Saved to ~/doodle-linux-2/doodle-linux-2.3.iso"
