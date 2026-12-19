#!/bin/bash
set -e

ROOTFS="/tmp/doodle-work/rootfs"

cat << 'HUB' > "$ROOTFS/usr/local/bin/doodle-hub"
#!/bin/bash

install_to_disk() {
    DISKS=$(lsblk -d -n -o NAME,SIZE,MODEL | awk '{print "/dev/"$1 " (" $2 " " $3 ")"}')
    TARGET=$(zenity --list --title="Install Doodle Linux 2.0 to Disk" \
        --text="Select the target hard drive/SSD (WARNING: All data on selected disk will be erased):" \
        --column="Available Drives" $DISKS --width=540 --height=300)
    [ -z "$TARGET" ] && return
    DEV=$(echo "$TARGET" | awk '{print $1}')

    zenity --question --title="Confirm Installation" \
        --text="Install Doodle Linux 2.0 (Written by Lakshya Bhushan) onto $DEV?\nThis will format $DEV and install GRUB." || return

    xfce4-terminal --hold -e "sudo /usr/local/bin/install-doodle $DEV"
}

install_distro_env() {
    CHOICE=$(zenity --list --title="Doodle Multi-Distro & App Installer" \
        --text="Select extra Linux environments or hardcore 3D/Gaming suites:" \
        --column="Option" --column="Description" \
        "arch" "Arch Linux Subsystem (pacman + AUR + rolling edge packages)" \
        "ubuntu" "Ubuntu 24.04 Subsystem (apt + PPAs + Ubuntu developer stack)" \
        "mint" "Linux Mint Cinnamon Desktop & Nemo File Manager" \
        "debian" "Debian Sid Unstable Subsystem" \
        "gaming" "Hardcore Gaming Suite (Steam, Lutris, Heroic Launcher)" \
        "studio3d" "3D & Video Studio Suite (Blender, OBS Studio, Kdenlive, GIMP)" \
        "vscode" "Visual Studio Code + Docker Engine" \
        --width=680 --height=410)

    [ -z "$CHOICE" ] && return

    case "$CHOICE" in
        arch)
            xfce4-terminal --hold -e "bash -c 'distrobox create --name arch --image archlinux:latest --yes && distrobox enter arch'"
            ;;
        ubuntu)
            xfce4-terminal --hold -e "bash -c 'distrobox create --name ubuntu --image ubuntu:24.04 --yes && distrobox enter ubuntu'"
            ;;
        mint)
            xfce4-terminal --hold -e "sudo apt update && sudo apt install -y cinnamon-desktop-environment nemo"
            ;;
        debian)
            xfce4-terminal --hold -e "bash -c 'distrobox create --name debian-sid --image debian:sid --yes && distrobox enter debian-sid'"
            ;;
        gaming)
            xfce4-terminal --hold -e "flatpak install -y flathub com.valvesoftware.Steam net.lutris.Lutris com.heroicgameslauncher.hgl"
            ;;
        studio3d)
            xfce4-terminal --hold -e "flatpak install -y flathub org.blender.Blender com.obsproject.Studio org.kde.kdenlive org.gimp.GIMP"
            ;;
        vscode)
            xfce4-terminal --hold -e "flatpak install -y flathub com.visualstudio.code && sudo apt update && sudo apt install -y docker.io"
            ;;
    esac
}

while true; do
    ACTION=$(zenity --list --title="Doodle Linux 2.0 Hub — Written by Lakshya Bhushan" \
        --text="Welcome to Doodle Linux 2.0! Choose an action:" \
        --column="Task" --column="Details" \
        "install-os" "Install Doodle Linux 2.0 Permanently to Hard Drive / SSD" \
        "distros" "Install Extra Distros (Arch, Ubuntu, Mint, Debian) & 3D/Gaming Suites" \
        "software" "Open Visual App Store (GNOME Software + Flatpak)" \
        "synaptic" "Open Advanced Package Manager (Synaptic)" \
        "snapshots" "Open System Backup & Snapshots (Timeshift)" \
        --width=660 --height=360)

    [ -z "$ACTION" ] && exit 0
    case "$ACTION" in
        install-os) install_to_disk ;;
        distros) install_distro_env ;;
        software) gnome-software & ;;
        synaptic) pkexec synaptic & ;;
        snapshots) pkexec timeshift-gtk & ;;
    esac
done
HUB
chmod +x "$ROOTFS/usr/local/bin/doodle-hub"

mkdir -p "$ROOTFS/usr/share/applications" "$ROOTFS/home/lakshya/Desktop"
cat << 'DESK' > "$ROOTFS/usr/share/applications/doodle-hub.desktop"
[Desktop Entry]
Type=Application
Name=Doodle Installer & Distro Hub
Comment=Install Doodle Linux to Disk or Add Arch, Ubuntu, Mint, Gaming & 3D Tools
Exec=/usr/local/bin/doodle-hub
Icon=/usr/share/doodle/thunderbolt-logo.svg
Terminal=false
Categories=System;Settings;
DESK

cp "$ROOTFS/usr/share/applications/doodle-hub.desktop" "$ROOTFS/home/lakshya/Desktop/"
chmod +x "$ROOTFS/home/lakshya/Desktop/doodle-hub.desktop"

cat << 'INST_EOF' > "$ROOTFS/usr/local/bin/install-doodle"
#!/bin/bash
set -e
DISK="$1"
[ -z "$DISK" ] || [ ! -b "$DISK" ] && echo "Invalid disk: $DISK" && exit 1

echo "Installing Doodle Linux 2.0 (Written by Lakshya Bhushan) onto $DISK..."
parted -s "$DISK" mklabel msdos
parted -s "$DISK" mkpart primary ext4 1MiB 100%
parted -s "$DISK" set 1 boot on
sleep 2

PART="${DISK}1"
[ -b "${DISK}p1" ] && PART="${DISK}p1"

mkfs.ext4 -F -L "DOODLE_ROOT" "$PART"
mkdir -p /mnt/target
mount "$PART" /mnt/target

rsync -aAXv --exclude={"/dev/*","/proc/*","/sys/*","/tmp/*","/run/*","/mnt/*","/media/*","/lost+found","/lib/live/*"} / /mnt/target/
mkdir -p /mnt/target/{dev,proc,sys,tmp,run,mnt,media}

UUID=$(blkid -s UUID -o value "$PART")
echo "UUID=$UUID / ext4 errors=remount-ro 0 1" > /mnt/target/etc/fstab

mount --bind /dev /mnt/target/dev
mount --bind /proc /mnt/target/proc
mount --bind /sys /mnt/target/sys

chroot /mnt/target grub-install "$DISK"
chroot /mnt/target update-grub
umount -R /mnt/target

echo "DONE! Doodle Linux 2.0 is installed. Reboot and remove the live ISO/USB."
INST_EOF
chmod +x "$ROOTFS/usr/local/bin/install-doodle"
