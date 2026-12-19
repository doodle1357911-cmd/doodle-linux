#!/bin/bash
set -e

WORK_DIR="/tmp/doodle-work"
ROOTFS="$WORK_DIR/rootfs"

mount --bind /dev "$ROOTFS/dev" || true
mount --bind /dev/pts "$ROOTFS/dev/pts" || true
mount -t proc proc "$ROOTFS/proc" || true
mount -t sysfs sysfs "$ROOTFS/sys" || true

cat << 'CHROOT_CAL' > "$ROOTFS/setup-calamares.sh"
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y --no-install-recommends calamares calamares-settings-debian qml-module-qtquick2 qml-module-qtquick-controls2

mkdir -p /etc/calamares/branding/doodle

cat << 'BRAND' > /etc/calamares/branding/doodle/branding.desc
---
componentName:   doodle
welcomeStyleCalamares: true
welcomeExpandingLogo: true
windowExpanding: normal
windowSize: 960px,620px
windowPlacement: center

strings:
    productName:         Doodle Linux 2.0
    shortProductName:    Doodle Linux
    version:             2.0 (Flagship Edition)
    shortVersion:        2.0
    versionedName:       Doodle Linux 2.0 — Written by Lakshya Bhushan
    shortVersionedName:  Doodle Linux 2.0
    bootloaderEntryName: Doodle Linux
    productUrl:          https://github.com
    supportUrl:          https://github.com
    knownIssuesUrl:      https://github.com
    releaseNotesUrl:     https://github.com

images:
    productLogo:         "/usr/share/doodle/thunderbolt-logo.svg"
    productIcon:         "/usr/share/doodle/thunderbolt-logo.svg"
    productWelcome:      "/usr/share/doodle/thunderbolt-logo.svg"

slideshow:               "show.qml"

style:
   sidebarBackground:    "#0F172A"
   sidebarText:          "#F8FAFC"
   sidebarTextSelect:    "#0A0A0A"
   sidebarTextHighlight: "#FFD60A"
BRAND

cat << 'SLIDE' > /etc/calamares/branding/doodle/show.qml
import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation {
    id: presentation
    Timer {
        interval: 6000
        running: true
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }
    Slide {
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent
            color: "#0F172A"
            Column {
                anchors.centerIn: parent
                spacing: 18
                Image {
                    source: "/usr/share/doodle/thunderbolt-logo.svg"
                    width: 140; height: 140
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Installing Doodle Linux 2.0"
                    color: "#F8FAFC"
                    font.pixelSize: 28
                    font.bold: true
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Written by Lakshya Bhushan • Frosted Glass UI • Vulkan 3D & Gaming Ready"
                    color: "#FFD60A"
                    font.pixelSize: 16
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
        }
    }
}
SLIDE

cat << 'SETCONF' > /etc/calamares/settings.conf
---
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
  - localecfg
  - users
  - networkcfg
  - hwclock
  - services-systemd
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

mkdir -p /home/lakshya/Desktop /etc/skel/Desktop
cat << 'DESK' > /usr/share/applications/install-doodle-gui.desktop
[Desktop Entry]
Type=Application
Name=Install Doodle Linux 2.0
Comment=Graphical Step-by-Step System Setup Wizard
Exec=pkexec calamares
Icon=/usr/share/doodle/thunderbolt-logo.svg
Terminal=false
Categories=System;
DESK

cp /usr/share/applications/install-doodle-gui.desktop /home/lakshya/Desktop/
cp /usr/share/applications/install-doodle-gui.desktop /etc/skel/Desktop/
chmod +x /home/lakshya/Desktop/install-doodle-gui.desktop /etc/skel/Desktop/install-doodle-gui.desktop
chown -R lakshya:lakshya /home/lakshya/Desktop

apt-get clean
rm -rf /var/lib/apt/lists/*
CHROOT_CAL

chmod +x "$ROOTFS/setup-calamares.sh"
chroot "$ROOTFS" /setup-calamares.sh
rm -f "$ROOTFS/setup-calamares.sh"
