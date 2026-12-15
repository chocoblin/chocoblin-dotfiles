#!/usr/bin/env bash
set -euo pipefail

AUTO_YES=false
if [[ "${1:-}" == "-y" || "${1:-}" == "--yes" ]]; then
  AUTO_YES=true
fi

CSS_FILE="$HOME/.config/gtk-4.0/gtk-persistant.css"
DAEMON_FILE="$HOME/.local/bin/rewaita-sync.py"
SERVICE_FILE="$HOME/.config/systemd/user/rewaita-sync.service"
PALETTE_FILE="$HOME/.local/share/org.gnome.Ptyxis/palettes/Rewaita-Auto.palette"
ICON_DIR="$HOME/.local/share/icons/Papirus-Custom"

ITEMS=(
  "Zero-seam Ptyxis CSS|$CSS_FILE"
  "Rewaita sync daemon|$DAEMON_FILE"
  "Systemd user service|$SERVICE_FILE"
  "Ptyxis auto palette|$PALETTE_FILE"
  "Custom Papirus icons|$ICON_DIR"
)

echo "============================================================"
echo " Pre-Flight Audit (gnome-fedora automation)"
echo "============================================================"

EXISTING_COUNT=0
for entry in "${ITEMS[@]}"; do
  label="${entry%%|*}"
  path="${entry##*|}"
  if [[ -e "$path" ]]; then
    echo "  [EXISTS] $label ($path)"
    ((EXISTING_COUNT+=1))
  else
    echo "  [NEW]    $label ($path)"
  fi
done
echo "============================================================"

MODE="all"
if [[ "$AUTO_YES" == false ]]; then
  if [[ "$EXISTING_COUNT" -gt 0 ]]; then
    echo ""
    echo "Found $EXISTING_COUNT existing component(s)."
    read -rp "How would you like to proceed? [y = overwrite all / s = ask per file / n = cancel]: " CHOICE
    case "${CHOICE,,}" in
      y|yes) MODE="all" ;;
      s|selective) MODE="selective" ;;
      *) echo "Aborted. No changes made."; exit 0 ;;
    esac
  else
    read -rp "No conflicts found. Proceed with setup? [Y/n]: " CHOICE
    case "${CHOICE,,}" in
      n|no) echo "Aborted. No changes made."; exit 0 ;;
      *) MODE="all" ;;
    esac
  fi
fi

should_write() {
  local target="$1"
  local label="$2"
  if [[ ! -e "$target" || "$MODE" == "all" ]]; then
    return 0
  fi
  read -rp "  -> Overwrite existing $label ($target)? [y/N]: " ans
  [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]]
}

echo ""
if should_write "$CSS_FILE" "Zero-seam Ptyxis CSS"; then
  echo "==> [1/5] Writing zero-seam Ptyxis CSS ($CSS_FILE)..."
  mkdir -p "$(dirname "$CSS_FILE")"
  cat << 'EOF' > "$CSS_FILE"
/* Persistent customizations - never overwritten by Rewaita */
window headerbar,
window .top-bar {
  box-shadow: none;
  border-bottom: none;
}
EOF
else
  echo "==> [1/5] Skipping $CSS_FILE (kept existing)."
fi

if should_write "$DAEMON_FILE" "Rewaita sync daemon"; then
  echo "==> [2/5] Installing dynamic theme sync daemon ($DAEMON_FILE)..."
  mkdir -p "$(dirname "$DAEMON_FILE")"
  cat << 'EOF' > "$DAEMON_FILE"
#!/usr/bin/env python3
import colorsys
import configparser
import re
import shutil
import subprocess
import time
from pathlib import Path

HOME = Path.home()
REWAITA_CSS = HOME / ".config/gtk-4.0/rewaita.css"
DST_ICON = HOME / ".local/share/icons/Papirus-Custom"
PALETTE_DIR = HOME / ".local/share/org.gnome.Ptyxis/palettes"
PALETTE_FILE = PALETTE_DIR / "Rewaita-Auto.palette"

GNOME_ACCENTS = {
    "blue": "#3584e4",
    "teal": "#2190a4",
    "green": "#3a944a",
    "yellow": "#c88800",
    "orange": "#ed5b00",
    "red": "#e62d42",
    "pink": "#d56199",
    "purple": "#9141ac",
    "slate": "#6f8396",
}

DEFAULT_DARK = {
    "Background": "#1f1f28",
    "Foreground": "#dcd7ba",
    "TitlebarBackground": "#1f1f28",
    "TitlebarForeground": "#dcd7ba",
    "Cursor": "#d27e99",
    "Color0": "#16161d", "Color1": "#c34043", "Color2": "#76946a", "Color3": "#c0a36e",
    "Color4": "#7e9cd8", "Color5": "#957fb8", "Color6": "#6a9589", "Color7": "#c8c093",
    "Color8": "#727169", "Color9": "#e82424", "Color10": "#98bb6c", "Color11": "#e6c384",
    "Color12": "#7fb4ca", "Color13": "#938aa9", "Color14": "#7aa89f", "Color15": "#dcd7ba",
}

DEFAULT_LIGHT = {
    "Background": "#c9e4d4",
    "Foreground": "#3C6746",
    "TitlebarBackground": "#c9e4d4",
    "TitlebarForeground": "#3C6746",
    "Cursor": "#3C6746",
    "Color0": "#2c4a34", "Color1": "#b84b4b", "Color2": "#3C6746", "Color3": "#966f2b",
    "Color4": "#3c6482", "Color5": "#765485", "Color6": "#35706d", "Color7": "#b4d0bf",
    "Color8": "#55785e", "Color9": "#cc5252", "Color10": "#4a7d56", "Color11": "#ab8035",
    "Color12": "#497596", "Color13": "#886299", "Color14": "#40827f", "Color15": "#e2f2e8",
}

def find_src_papirus():
    for candidate in [
        Path("/usr/share/icons/Papirus"),
        Path("/usr/local/share/icons/Papirus"),
        HOME / ".local/share/icons/Papirus",
    ]:
        if candidate.is_dir():
            return candidate
    return None

def hex_to_rgb(hex_str):
    hex_str = hex_str.lstrip("#")
    return tuple(int(hex_str[i:i+2], 16) / 255.0 for i in (0, 2, 4))

def rgb_to_hex(rgb):
    return "#{:02x}{:02x}{:02x}".format(*(max(0, min(255, int(round(c * 255)))) for c in rgb))

def blend_hex(c1, c2, weight=0.20):
    r1, g1, b1 = hex_to_rgb(c1)
    r2, g2, b2 = hex_to_rgb(c2)
    return rgb_to_hex((
        r1 * (1 - weight) + r2 * weight,
        g1 * (1 - weight) + g2 * weight,
        b1 * (1 - weight) + b2 * weight,
    ))

def derive_shades(base_hex, bg_hex):
    front = blend_hex(base_hex, bg_hex, weight=0.20)
    r, g, b = hex_to_rgb(front)
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    back = rgb_to_hex(colorsys.hls_to_rgb(h, max(0.08, l * 0.82), s))
    glyph = rgb_to_hex(colorsys.hls_to_rgb(h, max(0.06, l * 0.36), min(1.0, s * 1.1)))
    return front, back, glyph

def get_state():
    scheme = subprocess.check_output(
        ["gsettings", "get", "org.gnome.desktop.interface", "color-scheme"],
        text=True,
    ).strip().strip("'")
    is_dark = (scheme == "prefer-dark")

    bg_hex = "#1f1f28" if is_dark else "#c9e4d4"
    fg_hex = "#dcd7ba" if is_dark else "#3C6746"

    accent_out = subprocess.check_output(
        ["gsettings", "get", "org.gnome.desktop.interface", "accent-color"],
        text=True,
    ).strip().strip("'")
    accent_hex = GNOME_ACCENTS.get(accent_out, "#3584e4")

    if REWAITA_CSS.exists():
        css = REWAITA_CSS.read_text(errors="ignore")
        bg_match = re.search(r"--window-bg-color:\s*(#[0-9a-fA-F]{6})", css)
        if bg_match:
            bg_hex = bg_match.group(1)
        fg_match = re.search(r"--window-fg-color:\s*(#[0-9a-fA-F]{6})", css)
        if fg_match:
            fg_hex = fg_match.group(1)
        acc_match = re.search(r"(?:@define-color\s+accent_bg_color|--accent-bg-color:)\s*(#[0-9a-fA-F]{6})", css)
        if acc_match:
            accent_hex = acc_match.group(1)

    return accent_hex, bg_hex, fg_hex, is_dark

def set_ptyxis_palette_all_profiles():
    uuids = set()
    try:
        default_prof = subprocess.check_output(
            ["gsettings", "get", "org.gnome.Ptyxis", "default-profile-uuid"],
            text=True,
        ).strip().strip("'")
        if default_prof:
            uuids.add(default_prof)
    except Exception:
        pass

    try:
        prof_list = subprocess.check_output(
            ["gsettings", "get", "org.gnome.Ptyxis", "profile-uuids"],
            text=True,
        ).strip()
        for match in re.findall(r"[0-9a-fA-F-]{36}", prof_list):
            uuids.add(match)
    except Exception:
        pass

    try:
        dconf_dirs = subprocess.check_output(
            ["dconf", "list", "/org/gnome/Ptyxis/Profiles/"],
            text=True,
        ).splitlines()
        for d in dconf_dirs:
            clean = d.strip().rstrip("/")
            if clean:
                uuids.add(clean)
    except Exception:
        pass

    for uid in uuids:
        subprocess.run(
            ["dconf", "write", f"/org/gnome/Ptyxis/Profiles/{uid}/palette", "'Rewaita-Auto'"],
            check=False,
        )

def update_ptyxis_palette(accent_hex, bg_hex, fg_hex, is_dark):
    PALETTE_DIR.mkdir(parents=True, exist_ok=True)
    cfg = configparser.ConfigParser()
    cfg.optionxform = str

    if PALETTE_FILE.exists():
        cfg.read(PALETTE_FILE)

    if "Palette" not in cfg:
        cfg["Palette"] = {"Name": "Rewaita Auto", "Primary": "true", "UseSystemAccent": "true"}
    if "Dark" not in cfg:
        cfg["Dark"] = DEFAULT_DARK.copy()
    if "Light" not in cfg:
        cfg["Light"] = DEFAULT_LIGHT.copy()

    section = "Dark" if is_dark else "Light"
    cfg[section]["Background"] = bg_hex
    cfg[section]["TitlebarBackground"] = bg_hex
    cfg[section]["Foreground"] = fg_hex
    cfg[section]["TitlebarForeground"] = fg_hex
    cfg[section]["Cursor"] = accent_hex

    with open(PALETTE_FILE, "w") as f:
        cfg.write(f, space_around_delimiters=False)

    set_ptyxis_palette_all_profiles()

def apply_papirus(accent_hex, bg_hex, is_dark):
    src_icon = find_src_papirus()
    if not src_icon:
        return

    if not DST_ICON.exists():
        DST_ICON.parent.mkdir(parents=True, exist_ok=True)
        shutil.copytree(src_icon, DST_ICON, symlinks=True)

    base_inherit = "Papirus-Dark" if is_dark else "Papirus-Light"
    idx = DST_ICON / "index.theme"
    if idx.exists():
        txt = idx.read_text()
        txt = re.sub(r"^Name=.*$", "Name=Papirus-Custom", txt, count=1, flags=re.M)
        txt = re.sub(r"^Inherits=.*$", f"Inherits={base_inherit},breeze,hicolor", txt, count=1, flags=re.M)
        idx.write_text(txt)

    front, back, glyph = derive_shades(accent_hex, bg_hex)
    for size in ["16x16", "22x22", "24x24", "32x32", "48x48", "64x64"]:
        src_places = src_icon / size / "places"
        dst_places = DST_ICON / size / "places"
        if not src_places.exists():
            continue
        if dst_places.exists():
            shutil.rmtree(dst_places)
        shutil.copytree(src_places, dst_places, symlinks=True)

        for svg in dst_places.glob("*.svg"):
            if svg.is_symlink():
                continue
            text = svg.read_text(errors="ignore")
            text = re.sub(r"#5294e2", front, text, flags=re.I)
            text = re.sub(r"#4877b1|#325f97", back, text, flags=re.I)
            text = re.sub(r"#1d344f", glyph, text, flags=re.I)
            svg.write_text(text)

    subprocess.run(["gtk-update-icon-cache", "-f", "-t", str(DST_ICON)], check=False)
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", base_inherit], check=False)
    time.sleep(0.2)
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", "Papirus-Custom"], check=False)

if __name__ == "__main__":
    last_state = None
    while True:
        current_state = get_state()
        if current_state != last_state:
            accent_hex, bg_hex, fg_hex, is_dark = current_state
            update_ptyxis_palette(accent_hex, bg_hex, fg_hex, is_dark)
            apply_papirus(accent_hex, bg_hex, is_dark)
            last_state = current_state
        time.sleep(1.5)
EOF
  chmod +x "$DAEMON_FILE"
else
  echo "==> [2/5] Skipping $DAEMON_FILE (kept existing)."
fi

if should_write "$SERVICE_FILE" "Systemd user service"; then
  echo "==> [3/5] Setting up systemd user service ($SERVICE_FILE)..."
  mkdir -p "$(dirname "$SERVICE_FILE")"
  systemctl --user disable --now papirus-auto-accent.service >/dev/null 2>&1 || true

  cat << 'EOF' > "$SERVICE_FILE"
[Unit]
Description=Sync Ptyxis Palette and Papirus Folders with Rewaita
After=graphical-session.target

[Service]
ExecStart=/usr/bin/python3 %h/.local/bin/rewaita-sync.py
Restart=always

[Install]
WantedBy=default.target
EOF
else
  echo "==> [3/5] Skipping $SERVICE_FILE (kept existing)."
fi

echo "==> [4/5] Applying adw-gtk3 & GNOME Shell User Themes..."
gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3' 2>/dev/null || true
if command -v gnome-extensions >/dev/null 2>&1; then
  gnome-extensions enable user-theme@gnome-shell-extensions.gcampax.github.com 2>/dev/null || true
fi
if [[ -d "$HOME/.local/share/themes/Rewaita" || -d "$HOME/.local/share/themes/rewaita" ]]; then
  THEME_NAME=$(basename "$(ls -d "$HOME/.local/share/themes/"[Rr]ewaita | head -n 1)")
  dconf write /org/gnome/shell/extensions/user-theme/name "'$THEME_NAME'" 2>/dev/null || true
fi

echo "==> [5/5] Reloading & starting rewaita-sync.service..."
systemctl --user daemon-reload
systemctl --user reset-failed >/dev/null 2>&1 || true
systemctl --user enable --now rewaita-sync.service
systemctl --user restart rewaita-sync.service

echo ""
echo "============================================================"
echo " Automation active! Remaining Manual Steps:"
echo "============================================================"
echo "  1. Ptyxis: Run 'pkill -9 ptyxis' and reopen so 'Rewaita-Auto'"
echo "     takes effect across all profiles."
echo "  2. Firefox: Fully quit and reopen Firefox to apply Firefox GNOME"
echo "     Theme + Rewaita colors (ensure 'Generate Firefox CSS Theme'"
echo "     is enabled in Rewaita -> Fine Tune)."
echo "  3. GNOME Shell (if top bar didn't theme yet): Log out & back in"
echo "     so User Themes extension loads, or select Rewaita in Tweaks."
echo "  4. Optional extras (e.g., GDM login screen theming): Follow the"
echo "     latest instructions on the Rewaita repo/wiki as they may change:"
echo "     https://github.com/SwordPuffin/Rewaita"
echo "============================================================"