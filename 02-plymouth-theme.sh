#!/bin/bash
set -e

ROOTFS="/tmp/doodle-work/rootfs"
THEME_DIR="$ROOTFS/usr/share/plymouth/themes/doodle-thunder"
mkdir -p "$THEME_DIR"

python3 - << 'PYEOF'
from PIL import Image, ImageDraw, ImageFont

W, H = 260, 260
bolt = [(150, 14), (46, 144), (122, 144), (94, 246), (214, 110), (134, 110)]

img_empty = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d_e = ImageDraw.Draw(img_empty)
d_e.polygon(bolt, fill=(28, 34, 46, 255), outline=(10, 10, 10, 255), width=12)
img_empty.save("/tmp/doodle-work/rootfs/usr/share/plymouth/themes/doodle-thunder/bolt_empty.png")

img_full = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d_f = ImageDraw.Draw(img_full)
d_f.polygon(bolt, fill=(255, 214, 10, 255), outline=(10, 10, 10, 255), width=12)
img_full.save("/tmp/doodle-work/rootfs/usr/share/plymouth/themes/doodle-thunder/bolt_full.png")

banner = Image.new("RGBA", (640, 110), (0, 0, 0, 0))
d_b = ImageDraw.Draw(banner)
try:
    f_title = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 34)
    f_sub = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 20)
except Exception:
    f_title = ImageFont.load_default()
    f_sub = ImageFont.load_default()

d_b.text((320, 25), "DOODLE LINUX 2.0", fill=(248, 250, 252, 255), font=f_title, anchor="mm")
d_b.text((320, 72), "Written by Lakshya Bhushan", fill=(255, 214, 10, 255), font=f_sub, anchor="mm")
banner.save("/tmp/doodle-work/rootfs/usr/share/plymouth/themes/doodle-thunder/credits.png")

bar_bg = Image.new("RGBA", (360, 14), (30, 41, 59, 255))
ImageDraw.Draw(bar_bg).rectangle([0, 0, 359, 13], outline=(10, 10, 10, 255), width=2)
bar_bg.save("/tmp/doodle-work/rootfs/usr/share/plymouth/themes/doodle-thunder/bar_bg.png")

bar_fg = Image.new("RGBA", (356, 10), (255, 214, 10, 255))
bar_fg.save("/tmp/doodle-work/rootfs/usr/share/plymouth/themes/doodle-thunder/bar_fg.png")
PYEOF

cat << 'PLY' > "$THEME_DIR/doodle-thunder.plymouth"
[Plymouth Theme]
Name=Doodle Thunder
Description=Animated Charging Thunderbolt Boot Splash by Lakshya Bhushan
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/doodle-thunder
ScriptFile=/usr/share/plymouth/themes/doodle-thunder/doodle-thunder.script
PLY

cat << 'PSCRIPT' > "$THEME_DIR/doodle-thunder.script"
Window.SetBackgroundTopColor(0.03, 0.05, 0.09);
Window.SetBackgroundBottomColor(0.01, 0.02, 0.04);

bolt_empty_img = Image("bolt_empty.png");
bolt_full_img = Image("bolt_full.png");
credits_img = Image("credits.png");
bar_bg_img = Image("bar_bg.png");
bar_fg_img = Image("bar_fg.png");

cx = Window.GetWidth() / 2;
cy = Window.GetHeight() / 2 - 65;

empty_sprite = Sprite(bolt_empty_img);
empty_sprite.SetPosition(cx - bolt_empty_img.GetWidth() / 2, cy - bolt_empty_img.GetHeight() / 2, 1);

full_sprite = Sprite(bolt_full_img);
full_sprite.SetPosition(cx - bolt_full_img.GetWidth() / 2, cy - bolt_full_img.GetHeight() / 2, 2);

credits_sprite = Sprite(credits_img);
credits_sprite.SetPosition(cx - credits_img.GetWidth() / 2, cy + 150, 2);

bar_bg_sprite = Sprite(bar_bg_img);
bar_bg_sprite.SetPosition(cx - bar_bg_img.GetWidth() / 2, cy + 215, 1);

bar_fg_sprite = Sprite(bar_fg_img);
bar_fg_sprite.SetPosition(cx - bar_fg_img.GetWidth() / 2, cy + 217, 2);

progress = 0.05;

fun boot_progress_callback(duration, p) {
    if (p > progress) progress = p;
    if (progress > 1.0) progress = 1.0;

    h = bolt_full_img.GetHeight();
    crop_h = Math.Int(h * progress);
    if (crop_h < 1) crop_h = 1;
    cropped_bolt = bolt_full_img.Crop(0, h - crop_h, bolt_full_img.GetWidth(), crop_h);
    full_sprite.SetImage(cropped_bolt);
    full_sprite.SetPosition(cx - bolt_full_img.GetWidth() / 2, (cy - h / 2) + (h - crop_h), 2);

    bw = bar_fg_img.GetWidth();
    crop_w = Math.Int(bw * progress);
    if (crop_w < 1) crop_w = 1;
    cropped_bar = bar_fg_img.Crop(0, 0, crop_w, bar_fg_img.GetHeight());
    bar_fg_sprite.SetImage(cropped_bar);
}

Plymouth.SetBootProgressFunction(boot_progress_callback);
PSCRIPT

chroot "$ROOTFS" plymouth-set-default-theme -R doodle-thunder
