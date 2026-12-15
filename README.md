# chocoblin-dotfiles

Modular dotfiles and dynamic theming automations organized by Desktop Environment & OS.

## Repository Structure
```text
chocoblin-dotfiles/
├── README.md
├── install.sh              # Root router script
└── gnome-fedora/           # Nobara / Fedora GNOME dynamic Rewaita rice
    ├── 1-install-prereqs.sh
    └── 2-setup-automation.sh
```

---

## Setup Guide (`gnome-fedora`)

Keeps **Rewaita**, **GTK3/GTK4 Flatpaks**, **GNOME Shell**, **Firefox**, **Ptyxis**, and **Papirus** folder icons synchronized dynamically across Dark and Light modes without hardcoded hex values.

### 1. Clone & Install Prerequisites
```bash
git clone https://github.com/chocoblin/chocoblin-dotfiles.git
cd chocoblin-dotfiles
./install.sh --step1
```
*(Installs Papirus, `adw-gtk3-theme`, `User Themes` extension, Flatpak/Flathub, Rewaita, Ptyxis, global GTK-3.0/GTK-4.0 Flatpak overrides, and `firefox-gnome-theme`.)*

### 2. Apply Base Themes (Manual Step)
1. Open **Rewaita** and select your preferred **Dark** and **Light** themes (e.g., *Kanagawa* for Dark, *Thorn* for Light).
2. In **Rewaita → Fine Tune**, enable **Generate Firefox CSS Theme**.
3. Open **GNOME Settings → Appearance** and choose your accent color.

### 3. Enable Dynamic Sync Automation
```bash
./install.sh --step2
```
*(Pass `-y` or `--yes` via `./install.sh --step2 -y` to skip the interactive pre-flight prompt and overwrite existing configs automatically.)*

---

## Troubleshooting & Service Management
- **Check watcher status:** `systemctl --user status rewaita-sync.service`
- **View logs:** `journalctl --user -u rewaita-sync.service -n 30`
- **Restart watcher:** `systemctl --user restart rewaita-sync.service`
