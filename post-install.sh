#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Arch Linux Post-Install Script
# Menjalankan setup AUR (yay), snap-pac, VS Code, dan menyalin dotfiles Hyprland
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ $EUID -eq 0 ]]; then
    echo "Error: Jangan jalankan script ini sebagai root. Jalankan sebagai user biasa."
    exit 1
fi

echo "[1/5] Memastikan koneksi internet & update sistem..."
if ! ping -c 1 -W 3 archlinux.org &>/dev/null; then
    echo "Belum terhubung ke internet. Membuka nmtui untuk sambung Wi-Fi..."
    nmtui
fi
sudo pacman -Syu --noconfirm

echo "[2/5] Menginstall yay (AUR Helper)..."
if ! command -v yay &>/dev/null; then
    TMP_DIR="$(mktemp -d)"
    git clone https://aur.archlinux.org/yay-bin.git "$TMP_DIR/yay-bin"
    (cd "$TMP_DIR/yay-bin" && makepkg -si --noconfirm)
    rm -rf "$TMP_DIR"
fi

echo "[3/5] Menginstall paket AUR (snap-pac, VS Code, msi-ec-dkms-git)..."
yay -S --needed --noconfirm snap-pac visual-studio-code-bin msi-ec-dkms-git

echo "[4/5] Mengkonfigurasi MSI EC Fan Control (fanboost, fanmode, fanstatus)..."
echo "msi-ec" | sudo tee /etc/modules-load.d/msi-ec.conf >/dev/null
sudo modprobe msi-ec || true

sudo tee /usr/local/bin/fanmode >/dev/null <<'EOF'
#!/usr/bin/env bash
case "${1:-}" in
  silent|auto|basic|advanced)
    echo "$1" | sudo tee /sys/devices/platform/msi-ec/fan_mode >/dev/null
    echo "Fan mode: $1"
    ;;
  *)
    echo "Usage: fanmode {silent|auto|basic|advanced}"
    exit 1
    ;;
esac
EOF

sudo tee /usr/local/bin/fanboost >/dev/null <<'EOF'
#!/usr/bin/env bash
case "${1:-}" in
  on|off)
    echo "$1" | sudo tee /sys/devices/platform/msi-ec/cooler_boost >/dev/null
    echo "Cooler boost: $1"
    ;;
  *)
    echo "Usage: fanboost {on|off}"
    exit 1
    ;;
esac
EOF

sudo tee /usr/local/bin/fanstatus >/dev/null <<'EOF'
#!/usr/bin/env bash
echo "=== FAN MODE ==="
cat /sys/devices/platform/msi-ec/fan_mode
echo ""
echo "=== COOLER BOOST ==="
cat /sys/devices/platform/msi-ec/cooler_boost
EOF

sudo chmod +x /usr/local/bin/fanmode /usr/local/bin/fanboost /usr/local/bin/fanstatus

echo "[5/5] Menerapkan konfigurasi dotfiles (Hyprland, Waybar, Kitty)..."
mkdir -p ~/.config/{hypr,waybar,kitty}
cp -f "$SCRIPT_DIR/dotfiles/hypr/hyprland.conf" ~/.config/hypr/hyprland.conf
cp -f "$SCRIPT_DIR/dotfiles/hypr/hyprlock.conf" ~/.config/hypr/hyprlock.conf
cp -f "$SCRIPT_DIR/dotfiles/hypr/hypridle.conf" ~/.config/hypr/hypridle.conf
cp -f "$SCRIPT_DIR/dotfiles/waybar/config.jsonc" ~/.config/waybar/config.jsonc
cp -f "$SCRIPT_DIR/dotfiles/waybar/style.css" ~/.config/waybar/style.css
cp -f "$SCRIPT_DIR/dotfiles/kitty/kitty.conf" ~/.config/kitty/kitty.conf

sudo grub-mkconfig -o /boot/grub/grub.cfg

echo ""
echo "============================================================"
echo "  POST-INSTALL SELESAI!"
echo "============================================================"
echo "Silakan restart sekali lagi (reboot) atau reload Hyprland."
echo "Shortcut penting Hyprland:"
echo "  - Super + Q     : Buka Terminal (Kitty)"
echo "  - Super + Space : Buka App Launcher (Wofi)"
echo "  - Super + E     : Buka File Manager (Thunar)"
echo "  - Super + B     : Buka Browser (Firefox)"
echo "  - Super + C     : Tutup jendela aktif"
echo "  - Super + 1..9  : Pindah workspace"
echo "============================================================"
