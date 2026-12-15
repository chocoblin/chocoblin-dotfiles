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

Keeps **Rewaita**, **Ptyxis**, and **Papirus** folder icons synchronized dynamically across Dark and Light modes without hardcoded hex values.

### 1. Clone & Install Prerequisites
```bash
git clone https://github.com/chocoblin/chocoblin-dotfiles.git
cd chocoblin-dotfiles
./install.sh --step1
```

### 2. Apply Base Themes (Manual Step)
1. Open **Rewaita** and select your preferred **Dark** and **Light** themes (e.g., *Kanagawa* for Dark, *Thorn* for Light) so `~/.config/gtk-4.0/rewaita.css` is generated.
2. Open **GNOME Settings → Appearance** and choose your accent color.

### 3. Enable Dynamic Sync Automation
```bash
./install.sh --step2
```
*(Pass `-y` or `--yes` via `./install.sh --step2 -y` to skip the interactive pre-flight prompt and overwrite existing configs automatically.)*

Restart Ptyxis (`pkill -9 ptyxis`) if it was already open to load the generated `Rewaita Auto` palette and zero-seam CSS.

---

## Troubleshooting & Service Management
- **Check watcher status:** `systemctl --user status rewaita-sync.service`
- **View logs:** `journalctl --user -u rewaita-sync.service -n 30`
- **Restart watcher:** `systemctl --user restart rewaita-sync.service`
