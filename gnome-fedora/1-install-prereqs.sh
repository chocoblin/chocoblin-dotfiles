#!/usr/bin/env bash
set -euo pipefail

echo "==> [1/4] Checking Papirus Icon Theme..."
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

echo "==> [2/4] Checking Flatpak & Flathub..."
if ! command -v flatpak >/dev/null 2>&1; then
  echo "    Flatpak not found. Installing..."
  if command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y flatpak
  fi
fi
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo >/dev/null 2>&1 || true

echo "==> [3/4] Checking Rewaita & Ptyxis..."
if ! flatpak list --app | grep -q "io.github.swordpuffin.rewaita"; then
  echo "    Installing Rewaita via Flatpak..."
  flatpak install --user -y flathub io.github.swordpuffin.rewaita
else
  echo "    Rewaita is already installed."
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

echo "==> [4/4] Applying Flatpak GTK-4.0 Overrides..."
mkdir -p "$HOME/.config/gtk-4.0"
flatpak --user override --filesystem=xdg-config/gtk-4.0:rw io.github.swordpuffin.rewaita
if flatpak list --app | grep -q "app.devsuite.Ptyxis"; then
  flatpak --user override --filesystem=xdg-config/gtk-4.0:ro app.devsuite.Ptyxis
fi

echo ""
echo "============================================================"
echo " Prerequisites complete!"
echo " Next steps before running ./install.sh --step2:"
echo "  1. Open Rewaita and apply your Dark & Light themes."
echo "  2. Open GNOME Settings -> Appearance and pick your accent."
echo "  3. Run: ./install.sh --step2"
echo "============================================================"
