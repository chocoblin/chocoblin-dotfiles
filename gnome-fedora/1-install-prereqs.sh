#!/usr/bin/env bash
set -euo pipefail

echo "==> [1/7] Checking Papirus Icon Theme..."
PAPIRUS_FOUND=""
for dir in "/usr/share/icons/Papirus" "/usr/local/share/icons/Papirus" "$HOME/.local/share/icons/Papirus"; do
  if [[ -d "$dir" ]]; then
    PAPIRUS_FOUND="$dir"
    break
  fi
done

if [[ -n "$PAPIRUS_FOUND" ]]; then
  echo "    Found Papirus at: $PAPIRUS_FOUND"
else
  echo "    Papirus not found. Installing..."
  if command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y papirus-icon-theme
  elif command -v apt >/dev/null 2>&1; then
    sudo apt update && sudo apt install -y papirus-icon-theme
  else
    wget -qO- https://git.io/papirus-icon-theme-install | env DESTDIR="$HOME/.local/share/icons" sh
  fi
fi

echo "==> [2/7] Checking adw-gtk3 & GNOME User Themes extension..."
if command -v dnf >/dev/null 2>&1; then
  sudo dnf install -y adw-gtk3-theme gnome-shell-extension-user-theme gnome-tweaks >/dev/null 2>&1 || true
elif command -v apt >/dev/null 2>&1; then
  sudo apt install -y adw-gtk3-theme gnome-shell-extension-user-theme gnome-tweaks >/dev/null 2>&1 || true
fi

echo "==> [3/7] Checking Flatpak & Flathub..."
if ! command -v flatpak >/dev/null 2>&1; then
  if command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y flatpak
  fi
fi
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo >/dev/null 2>&1 || true

echo "==> [4/7] Checking Rewaita, GDM Settings & Ptyxis..."
if ! flatpak list --app | grep -q "io.github.swordpuffin.rewaita"; then
  echo "    Installing Rewaita via Flatpak..."
  flatpak install --user -y flathub io.github.swordpuffin.rewaita
else
  echo "    Rewaita is already installed."
fi

if ! flatpak list --app | grep -q "io.github.realmazharhussain.GdmSettings"; then
  echo "    Installing GDM Settings via Flatpak..."
  flatpak install --user -y flathub io.github.realmazharhussain.GdmSettings
else
  echo "    GDM Settings is already installed."
fi

if ! command -v ptyxis >/dev/null 2>&1 && ! flatpak list --app | grep -q "app.devsuite.Ptyxis"; then
  echo "    Ptyxis not found. Installing..."
  if command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y ptyxis
  else
    flatpak install --user -y flathub app.devsuite.Ptyxis
  fi
else
  echo "    Ptyxis is already installed."
fi

echo "==> [5/7] Applying Flatpak GTK-3.0, GTK-4.0 & GDM Overrides..."
mkdir -p "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0" "$HOME/.local/share/themes" "$HOME/.config/autostart"
sudo flatpak override --filesystem=xdg-config/gtk-3.0:rw
sudo flatpak override --filesystem=xdg-config/gtk-4.0:rw
flatpak --user override --filesystem=xdg-config/gtk-3.0:rw io.github.swordpuffin.rewaita
flatpak --user override --filesystem=xdg-config/gtk-4.0:rw io.github.swordpuffin.rewaita
sudo flatpak override io.github.realmazharhussain.GdmSettings --filesystem="$HOME/.local/share/themes/rewaita" 2>/dev/null || true

echo "==> [6/7] Checking Firefox GNOME Theme..."
FF_DIR=""
for candidate in "$HOME/.mozilla/firefox" "$HOME/.var/app/org.mozilla.firefox/.mozilla/firefox"; do
  if [[ -d "$candidate" ]]; then
    FF_DIR="$candidate"
    break
  fi
done

if [[ -n "$FF_DIR" ]]; then
  PROFILE_DIR=$(find "$FF_DIR" -maxdepth 1 -type d \( -name "*.default-release" -o -name "*.default" \) | head -n 1)
  if [[ -n "$PROFILE_DIR" ]]; then
    if [[ ! -d "$PROFILE_DIR/chrome/firefox-gnome-theme" ]]; then
      echo "    Installing firefox-gnome-theme into $PROFILE_DIR..."
      mkdir -p "$PROFILE_DIR/chrome"
      git clone --depth=1 https://github.com/rafaelmardojai/firefox-gnome-theme.git "$PROFILE_DIR/chrome/firefox-gnome-theme"
      if ! grep -q "toolkit.legacyUserProfileCustomizations.stylesheets" "$PROFILE_DIR/user.js" 2>/dev/null; then
        echo 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);' >> "$PROFILE_DIR/user.js"
      fi
      for css_target in userChrome.css userContent.css; do
        if [[ ! -f "$PROFILE_DIR/chrome/$css_target" ]] || ! grep -q "firefox-gnome-theme" "$PROFILE_DIR/chrome/$css_target"; then
          printf '@import "firefox-gnome-theme/%s";
' "$css_target" >> "$PROFILE_DIR/chrome/$css_target"
        fi
      done
    else
      echo "    firefox-gnome-theme already present in $PROFILE_DIR."
    fi
  else
    echo "    Firefox profile not found yet (launch Firefox once first, then re-run --step1 if needed)."
  fi
else
  echo "    Firefox directory not found (skipping firefox-gnome-theme)."
fi

echo "==> [7/7] Step 1 summary..."
echo ""
echo "============================================================"
echo " Prerequisites complete! MANUAL CHECKLIST before --step2:"
echo " (Reference: https://github.com/SwordPuffin/Rewaita/wiki)"
echo "============================================================"
echo "  1. Open Rewaita -> select your Dark & Light themes"
echo "     (generates ~/.config/gtk-4.0/rewaita.css & Shell theme)."
echo "  2. In Rewaita -> Fine Tune tab -> enable:"
echo "     'Generate Firefox CSS Theme' (works alongside Firefox GNOME Theme)."
echo "  3. Open GNOME Settings -> Appearance -> pick your accent color."
echo "  4. Run: ./install.sh --step2"
echo "============================================================"