#!/bin/bash
set -e

WORK_DIR="/tmp/doodle-work"
ROOTFS="$WORK_DIR/rootfs"

DEB_HOST="http://deb.debian.org"
DEB_PATH="/debian"
SEC_HOST="http://security.debian.org"
SEC_PATH="/debian-security"

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y \
    debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin \
    grub-common mtools isolinux syslinux-common python3-pil

rm -rf "$WORK_DIR"
mkdir -p "$ROOTFS"

debootstrap --arch=amd64 bookworm "$ROOTFS" "${DEB_HOST}${DEB_PATH}"

mount --bind /dev "$ROOTFS/dev"
mount --bind /dev/pts "$ROOTFS/dev/pts"
mount -t proc proc "$ROOTFS/proc"
mount -t sysfs sysfs "$ROOTFS/sys"

cat << CHROOT_EOF > "$ROOTFS/install-packages.sh"
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

cat << SOURCES > /etc/apt/sources.list
deb ${DEB_HOST}${DEB_PATH} bookworm main contrib non-free non-free-firmware
deb ${DEB_HOST}${DEB_PATH} bookworm-updates main contrib non-free non-free-firmware
deb ${SEC_HOST}${SEC_PATH} bookworm-security main contrib non-free non-free-firmware
SOURCES

dpkg --add-architecture i386
apt-get update

apt-get install -y --no-install-recommends \
    linux-image-amd64 firmware-linux-free live-boot systemd-sysv \
    plymouth plymouth-themes grub-pc grub-efi-amd64-bin \
    parted gparted dosfstools e2fsprogs rsync timeshift

apt-get install -y --no-install-recommends \
    xorg xserver-xorg-video-all mesa-vulkan-drivers mesa-vulkan-drivers:i386 \
    libgl1-mesa-dri libgl1-mesa-dri:i386 vulkan-tools mesa-utils \
    gamemode mangohud ffmpeg vlc \
    gstreamer1.0-plugins-base gstreamer1.0-plugins-good \
    gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly gstreamer1.0-libav

apt-get install -y --no-install-recommends \
    xfce4 xfce4-goodies xfce4-terminal lightdm lightdm-gtk-greeter \
    picom papirus-icon-theme arc-theme \
    network-manager network-manager-gnome wpasupplicant \
    bluez blueman \
    pipewire pipewire-audio wireplumber pipewire-pulse alsa-utils pavucontrol \
    firefox-esr thunar-archive-plugin file-roller gvfs-backends \
    flatpak gnome-software gnome-software-plugin-flatpak synaptic \
    zenity dialog distrobox podman

apt-get install -y --no-install-recommends \
    build-essential gcc g++ gdb cmake make git curl wget unzip zip \
    python3 python3-pip python3-venv nodejs npm cargo rustc \
    default-jdk golang-go nano vim btop htop neofetch sudo \
    fonts-dejavu fonts-noto-color-emoji

FLATHUB_HOST="https://dl.flathub.org"
flatpak remote-add --if-not-exists flathub "${FLATHUB_HOST}/repo/flathub.flatpakrepo" || true

useradd -m -s /bin/bash -G sudo,audio,video,netdev,plugdev,bluetooth lakshya
echo "lakshya:doodle" | chpasswd
echo "root:doodle" | chpasswd
echo "lakshya ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/doodle

echo "doodle" > /etc/hostname
cat << HOSTS > /etc/hosts
127.0.0.1   localhost
127.0.1.1   doodle
HOSTS

cat << OSREL > /etc/os-release
PRETTY_NAME="Doodle Linux 2.0 (Flagship Edition)"
NAME="Doodle Linux"
VERSION_ID="2.0"
VERSION="2.0 (Written by Lakshya Bhushan)"
ID=doodle
ID_LIKE=debian
AUTHOR="Lakshya Bhushan"
OSREL

systemctl enable NetworkManager
systemctl enable bluetooth
systemctl enable lightdm

cat << SYSCTL > /etc/sysctl.d/99-doodle-performance.conf
vm.swappiness=10
fs.file-max=2097152
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
SYSCTL

apt-get clean
rm -rf /var/lib/apt/lists/*
CHROOT_EOF

chmod +x "$ROOTFS/install-packages.sh"
chroot "$ROOTFS" /install-packages.sh
rm -f "$ROOTFS/install-packages.sh"
