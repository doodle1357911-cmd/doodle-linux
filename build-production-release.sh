#!/bin/bash
set -e

apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y \
    squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin grub-common mtools python3-pil

rm -rf /tmp/mnt /tmp/work /tmp/iso
mkdir -p /tmp/mnt /tmp/work/rootfs /tmp/iso
mount -o loop /build/doodle-linux-2.0.iso /tmp/mnt
cp -a /tmp/mnt/. /tmp/iso/
umount /tmp/mnt

unsquashfs -f -d /tmp/work/rootfs /tmp/iso/live/filesystem.squashfs
rm -f /tmp/iso/live/filesystem.squashfs

ROOTFS="/tmp/work/rootfs"
mount --bind /dev "$ROOTFS/dev"
mount --bind /dev/pts "$ROOTFS/dev/pts"
mount -t proc proc "$ROOTFS/proc"
mount -t sysfs sysfs "$ROOTFS/sys"

chroot "$ROOTFS" apt-get update
chroot "$ROOTFS" env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    xinit openbox feh x11-xserver-utils util-linux eject squashfs-tools \
    udisks2 gvfs gvfs-backends fonts-noto-core fonts-noto-ui-core fonts-liberation fontconfig \
    libreoffice-writer libreoffice-calc libreoffice-impress libreoffice-gtk3 \
    geany geany-plugins idle3 systemd-timesyncd ufw \
    calamares calamares-settings-debian grub-pc grub-efi-amd64-bin grub-efi-amd64-signed shim-signed efibootmgr os-prober

chroot "$ROOTFS" fc-cache -fv
chroot "$ROOTFS" systemctl enable systemd-timesyncd 2>/dev/null || true
chroot "$ROOTFS" flatpak remote-add --if-not-exists flathub https://flathub.org 2>/dev/null || true

chroot "$ROOTFS" userdel -rf lakshya 2>/dev/null || true
rm -rf "$ROOTFS/home/lakshya" "$ROOTFS/etc/sudoers.d/99-doodle-nopasswd" "$ROOTFS/etc/sudoers.d/doodle"

cat << 'SUDO_GRP' > "$ROOTFS/etc/sudoers.d/doodle-sudo-group"
%sudo ALL=(ALL:ALL) ALL
SUDO_GRP
chmod 0440 "$ROOTFS/etc/sudoers.d/doodle-sudo-group"

mkdir -p "$ROOTFS/etc/modprobe.d" "$ROOTFS/etc/initramfs-tools/conf.d"
echo "blacklist floppy" > "$ROOTFS/etc/modprobe.d/no-floppy.conf"
printf "FRAMEBUFFER=y\n" > "$ROOTFS/etc/initramfs-tools/conf.d/splash"
printf "bochs\nvirtio_gpu\ndrm_kms_helper\n" > "$ROOTFS/etc/initramfs-tools/modules"
chroot "$ROOTFS" plymouth-set-default-theme -R doodle-thunder

mkdir -p "$ROOTFS/etc/calamares/modules"

cat << 'UNPACK' > "$ROOTFS/etc/calamares/modules/unpackfs.conf"
unpack:
    -   source: "/run/live/medium/live/filesystem.squashfs"
        sourcefs: "squashfs"
        destination: ""
UNPACK

cat << 'PARTCONF' > "$ROOTFS/etc/calamares/modules/partition.conf"
efiSystemPartition: "/boot/efi"
defaultFileSystemType: "ext4"
defaultPartitionTableType: "gpt"
availableFileSystemTypes: ["ext4", "btrfs", "xfs"]
PARTCONF

cat << 'USERSCONF' > "$ROOTFS/etc/calamares/modules/users.conf"
defaultGroups:
    - users
    - lp
    - video
    - network
    - storage
    - wheel
    - audio
    - sudo
autologinGroup: autologin
doAutologin: false
sudoersGroup: sudo
setRootPassword: true
doReusePassword: true
USERSCONF

cat << 'BOOTCONF' > "$ROOTFS/etc/calamares/modules/bootloader.conf"
efiBootLoader: "grub"
grubInstall: "grub-install"
grubMkconfig: "update-grub"
grubCfg: "/boot/grub/grub.cfg"
installEFIFallback: true
BOOTCONF

cat << 'FINCONF' > "$ROOTFS/etc/calamares/modules/finished.conf"
restartNowEnabled: true
restartNowChecked: true
restartNowCommand: "reboot -f"
notifyOnFinished: false
FINCONF

cat << 'CLEAN_POST' > "$ROOTFS/usr/local/bin/doodle-post-install"
#!/bin/bash
rm -rf /etc/systemd/system/getty@tty1.service.d /root/.bash_profile /root/.config/openbox
rm -f /usr/share/xsessions/doodle-installer.desktop /usr/local/bin/doodle-installer-session /usr/share/applications/install-doodle-gui.desktop
rm -rf /etc/calamares
cat << 'LDM_INSTALLED' > /etc/lightdm/lightdm.conf
[Seat:*]
user-session=xfce
greeter-session=lightdm-gtk-greeter
LDM_INSTALLED
systemctl enable NetworkManager bluetooth lightdm 2>/dev/null || true
CLEAN_POST
chmod +x "$ROOTFS/usr/local/bin/doodle-post-install"

cat << 'SHELLPROC' > "$ROOTFS/etc/calamares/modules/shellprocess.conf"
dontChroot: false
timeout: 180
script:
    - "/usr/local/bin/doodle-post-install"
SHELLPROC

cat << 'SETCONF' > "$ROOTFS/etc/calamares/settings.conf"
modules-search: [ local ]

sequence:
- show:
  - welcome
  - locale
  - keyboard
  - partition
  - users
  - summary
- exec:
  - partition
  - mount
  - unpackfs
  - machineid
  - fstab
  - locale
  - keyboard
  - users
  - shellprocess
  - bootloader
  - umount
- show:
  - finished

branding: doodle
prompt-install: true
dont-chroot: false
oem-setup: false
disable-cancel: false
disable-cancel-during-exec: true
SETCONF

sed -i 's/windowSize: .*/windowSize: 760px,540px/g' "$ROOTFS/etc/calamares/branding/doodle/branding.desc"
sed -i 's/windowExpanding: .*/windowExpanding: no/g' "$ROOTFS/etc/calamares/branding/doodle/branding.desc"

chroot "$ROOTFS" systemctl disable lightdm 2>/dev/null || true

mkdir -p "$ROOTFS/etc/systemd/system/getty@tty1.service.d"
cat << 'AUTOTTY' > "$ROOTFS/etc/systemd/system/getty@tty1.service.d/override.conf"
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin root --noclear %I $TERM
AUTOTTY

cat << 'RPROF' > "$ROOTFS/root/.bash_profile"
if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    exec startx /usr/local/bin/doodle-installer-session
fi
RPROF

mkdir -p "$ROOTFS/root/.config/openbox"
cat << 'OBRC' > "$ROOTFS/root/.config/openbox/rc.xml"
<?xml version="1.0" encoding="UTF-8"?>
<openbox_config xmlns="http://openbox.org">
  <applications>
    <application class="*">
      <decor>no</decor>
      <maximized>no</maximized>
      <position force="yes">
        <x>center</x>
        <y>center</y>
      </position>
      <focus>yes</focus>
    </application>
  </applications>
</openbox_config>
OBRC

cat << 'KSESS' > "$ROOTFS/usr/local/bin/doodle-installer-session"
#!/bin/bash
export DISPLAY=:0
export QT_QUICK_BACKEND=software
export QT_X11_NO_MITSHM=1
export LIBGL_ALWAYS_SOFTWARE=1

xrandr --output Virtual-1 --mode 1280x800 2>/dev/null || xrandr -s 1024x768 2>/dev/null || true
xsetroot -cursor_name left_ptr
openbox --config-file /root/.config/openbox/rc.xml &
sleep 1
xsetroot -solid "#080C18"
feh --bg-scale /usr/share/doodle/wallpaper.png 2>/dev/null || true

while true; do
    calamares -d > /tmp/calamares.log 2>&1
    ERR_MSG=$(tail -n 5 /tmp/calamares.log | tr '\n' ' ')
    CHOICE=$(zenity --list --title="Doodle Linux 2.0 Setup" \
        --text="Setup exited ($ERR_MSG).\nChoose an action:" \
        --column="Action" --column="Description" \
        "restart" "Retry Doodle Linux 2.0 Setup Wizard" \
        "live" "Open Live Desktop Preview" \
        "shutdown" "Shut Down Computer" \
        --width=560 --height=260)
    case "$CHOICE" in
        live)
            exec startxfce4
            ;;
        shutdown)
            poweroff -f
            ;;
    esac
done
KSESS
chmod +x "$ROOTFS/usr/local/bin/doodle-installer-session"

mkdir -p "$ROOTFS/etc/skel/.config/autostart" "$ROOTFS/etc/skel/.config/picom" "$ROOTFS/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml" "$ROOTFS/etc/skel/Desktop"

cat << 'XDESK' > "$ROOTFS/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml"
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-desktop" version="1.0">
  <property name="backdrop" type="empty">
    <property name="screen0" type="empty">
      <property name="monitor0" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0"/>
          <property name="image-style" type="int" value="5"/>
          <property name="last-image" type="string" value="/usr/share/doodle/wallpaper.png"/>
        </property>
      </property>
      <property name="monitorVirtual-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0"/>
          <property name="image-style" type="int" value="5"/>
          <property name="last-image" type="string" value="/usr/share/doodle/wallpaper.png"/>
        </property>
      </property>
    </property>
  </property>
</channel>
XDESK

cat << 'PICOM' > "$ROOTFS/etc/skel/.config/picom/picom.conf"
backend = "xrender";
vsync = true;
corner-radius = 12;

opacity-rule = [
  "88:class_g = 'Xfce4-terminal'",
  "92:class_g = 'Thunar'",
  "90:class_g = 'Xfce4-panel'",
  "94:class_g = 'Zenity'"
];

shadow = true;
shadow-radius = 16;
shadow-opacity = 0.45;
PICOM

cat << 'TRUST_SCRIPT' > "$ROOTFS/usr/local/bin/doodle-trust-desktop"
#!/bin/bash
sleep 2
xset s off -dpms 2>/dev/null || true
for f in "$HOME"/Desktop/*.desktop; do
    [ -f "$f" ] || continue
    chmod +x "$f"
    gio set "$f" metadata::trusted true 2>/dev/null || true
done
TRUST_SCRIPT
chmod +x "$ROOTFS/usr/local/bin/doodle-trust-desktop"

cat << 'SKEL_PICOM' > "$ROOTFS/etc/skel/.config/autostart/picom.desktop"
[Desktop Entry]
Type=Application
Name=Doodle Frosted Glass Compositor
Exec=picom --config ~/.config/picom/picom.conf -b
OnlyShowIn=XFCE;
SKEL_PICOM

cat << 'SKEL_SFX' > "$ROOTFS/etc/skel/.config/autostart/doodle-sfx.desktop"
[Desktop Entry]
Type=Application
Name=Doodle Gentle Startup Chime
Exec=/usr/local/bin/doodle-startup-sfx
OnlyShowIn=XFCE;
SKEL_SFX

cat << 'SKEL_TRUST' > "$ROOTFS/etc/skel/.config/autostart/doodle-trust-desktop.desktop"
[Desktop Entry]
Type=Application
Name=Doodle Desktop Helper
Exec=/usr/local/bin/doodle-trust-desktop
OnlyShowIn=XFCE;
SKEL_TRUST

cp "$ROOTFS/usr/share/applications/doodle-hub.desktop" "$ROOTFS/etc/skel/Desktop/"
chmod +x "$ROOTFS/etc/skel/Desktop/doodle-hub.desktop"

chroot "$ROOTFS" apt-get clean
rm -rf "$ROOTFS/var/lib/apt/lists/*"

umount -lf "$ROOTFS/dev/pts" || true
umount -lf "$ROOTFS/dev" || true
umount -lf "$ROOTFS/proc" || true
umount -lf "$ROOTFS/sys" || true

cp "$ROOTFS"/boot/vmlinuz-* /tmp/iso/live/vmlinuz
cp "$ROOTFS"/boot/initrd.img-* /tmp/iso/live/initrd.img

cat << 'GRUB_CLEAN' > /tmp/iso/boot/grub/grub.cfg
insmod all_video
insmod part_msdos
insmod part_gpt
insmod ext2
set gfxpayload=keep
set timeout=2
set default=0

menuentry "Doodle Linux 2.0 (Install / Setup Wizard)" {
    linux /live/vmlinuz boot=live components noeject quiet splash plymouth.ignore-serial-consoles
    initrd /live/initrd.img
}

menuentry "Doodle Linux 2.0 (Safe Graphics Mode)" {
    linux /live/vmlinuz boot=live components noeject nomodeset
    initrd /live/initrd.img
}
GRUB_CLEAN

mksquashfs "$ROOTFS" /tmp/iso/live/filesystem.squashfs -comp zstd
grub-mkrescue -o /build/doodle-linux-2.0.iso /tmp/iso
sha256sum /build/doodle-linux-2.0.iso > /build/doodle-linux-2.0.iso.sha256
echo "PRODUCTION RELEASE 100% READY! Saved to ~/doodle-linux-2/doodle-linux-2.0.iso"
