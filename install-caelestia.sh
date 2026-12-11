#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Opsional: Installer Tema / Desktop Shell Caelestia untuk Hyprland
# Jalankan HANYA setelah install-arch.sh dan post-install.sh selesai.
# ==============================================================================

if [[ $EUID -eq 0 ]]; then
    echo "Error: Jalankan script ini sebagai user biasa (bukan root)."
    exit 1
fi

if ! command -v yay &>/dev/null; then
    echo "Error: yay belum terinstall. Jalankan ./post-install.sh terlebih dahulu."
    exit 1
fi

echo "============================================================"
echo "  INSTALLER CAELESTIA (HYPRLAND THEME & SHELL)"
echo "============================================================"
echo "Script ini akan:"
echo "1. Membuat snapshot Btrfs cadangan sebelum perubahan."
echo "2. Menginstall caelestia-cli dari AUR."
echo "3. Menjalankan 'caelestia install' (mengganti tampilan Hyprland)."
echo ""
read -r -p "Lanjutkan install Caelestia? [y/N]: " CONFIRM
if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo "Dibatalkan."
    exit 0
fi

echo "[1/3] Membuat snapshot Btrfs sebelum install Caelestia..."
sudo snapper -c root create --description "Before Caelestia install"

echo "[2/3] Menginstall caelestia-cli dari AUR..."
yay -S --needed --noconfirm caelestia-cli

echo "[3/3] Menjalankan caelestia install..."
caelestia install

echo ""
echo "============================================================"
echo "  CAELESTIA SELESAI DIINSTALL!"
echo "============================================================"
echo "Silakan reboot agar seluruh komponen Caelestia berjalan bersih."
echo "Jika ingin update Caelestia di masa depan: caelestia update"
echo "Jika ingin kembali seperti semula: rollback snapshot di menu GRUB."
echo "============================================================"
