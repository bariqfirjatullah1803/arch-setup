#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Arch Linux Automated Installer (Reproducible Setup)
# Target Hardware: Intel Core i5-1235U, 8GB RAM, Intel Iris Xe, NVMe (UEFI)
# Stack: Hyprland + Btrfs (Snapper) + GRUB + zram + Coding Tools
# ==============================================================================

DISK="/dev/nvme0n1"
EFI_PART="${DISK}p1"
ROOT_PART="${DISK}p2"
HOSTNAME="arch-laptop"
TIMEZONE="Asia/Jakarta"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ $EUID -ne 0 ]]; then
    echo "Error: Jalankan script ini sebagai root (di Arch Live ISO)."
    exit 1
fi

if [[ ! -d /sys/firmware/efi ]]; then
    echo "Error: Sistem tidak boot dalam mode UEFI. Pastikan boot USB dalam mode UEFI."
    exit 1
fi

echo "============================================================"
echo "  ARCH LINUX INSTALLER - HYPRLAND + BTRFS + SNAPPER + GRUB"
echo "============================================================"
echo "PERINGATAN: Seluruh data di $DISK akan DIHAPUS PERMANEN!"
lsblk "$DISK"
echo ""
read -r -p "Ketik 'YES' (huruf besar) untuk melanjutkan: " CONFIRM
if [[ "$CONFIRM" != "YES" ]]; then
    echo "Instalasi dibatalkan."
    exit 1
fi

read -r -p "Masukkan username (default: bariq): " USERNAME
USERNAME="${USERNAME:-bariq}"

while true; do
    read -r -s -p "Masukkan password untuk user '$USERNAME' & root: " USER_PASS
    echo ""
    read -r -s -p "Ulangi password: " USER_PASS_CONFIRM
    echo ""
    if [[ -n "$USER_PASS" && "$USER_PASS" == "$USER_PASS_CONFIRM" ]]; then
        break
    fi
    echo "Password tidak cocok atau kosong, silakan coba lagi."
done

echo "[1/7] Sinkronisasi waktu & mirror tercepat..."
timedatectl set-ntp true
if command -v reflector &>/dev/null; then
    reflector --country Singapore,Indonesia --protocol https --latest 10 --sort rate --save /etc/pacman.d/mirrorlist || true
fi

echo "[2/7] Mempartisi $DISK (GPT UEFI: 1G EFI + sisa Btrfs)..."
umount -R /mnt 2>/dev/null || true
wipefs -af "$DISK"
sgdisk --zap-all "$DISK"
sgdisk -n 1:0:+1G -t 1:ef00 -c 1:"EFI" "$DISK"
sgdisk -n 2:0:0   -t 2:8300 -c 2:"ARCH" "$DISK"
partprobe "$DISK"
sleep 2

echo "[3/7] Memformat partisi & membuat Btrfs subvolumes..."
mkfs.fat -F32 -n EFI "$EFI_PART"
mkfs.btrfs -f -L ARCH "$ROOT_PART"

mount "$ROOT_PART" /mnt
btrfs subvolume create /mnt/@
btrfs subvolume create /mnt/@home
btrfs subvolume create /mnt/@log
btrfs subvolume create /mnt/@pkg
btrfs subvolume create /mnt/@.snapshots
umount /mnt

BTRFS_OPTS="noatime,compress=zstd:1,space_cache=v2"
mount -o "${BTRFS_OPTS},subvol=@" "$ROOT_PART" /mnt
mkdir -p /mnt/{boot/efi,home,var/log,var/cache/pacman/pkg,.snapshots}
mount -o "${BTRFS_OPTS},subvol=@home" "$ROOT_PART" /mnt/home
mount -o "${BTRFS_OPTS},subvol=@log" "$ROOT_PART" /mnt/var/log
mount -o "${BTRFS_OPTS},subvol=@pkg" "$ROOT_PART" /mnt/var/cache/pacman/pkg
mount -o "${BTRFS_OPTS},subvol=@.snapshots" "$ROOT_PART" /mnt/.snapshots
mount "$EFI_PART" /mnt/boot/efi

echo "[4/7] Menginstall base system, driver Intel, Hyprland, dan tools coding..."
pacstrap -K /mnt \
    base base-devel linux linux-headers linux-firmware intel-ucode dkms \
    grub efibootmgr btrfs-progs snapper grub-btrfs inotify-tools \
    networkmanager bluez bluez-utils \
    pipewire pipewire-alsa pipewire-pulse wireplumber sof-firmware alsa-ucm-conf alsa-utils \
    mesa vulkan-intel intel-media-driver \
    zram-generator sudo git curl wget unzip openssh zsh ufw reflector pacman-contrib thermald power-profiles-daemon \
    hyprland sddm waybar kitty wofi dunst hyprlock hypridle nwg-displays \
    plasma-desktop kscreen plasma-nm plasma-pa powerdevil bluedevil xdg-desktop-portal-kde \
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk polkit-kde-agent \
    qt5-wayland qt6-wayland thunar gvfs udisks2 grim slurp wl-clipboard \
    brightnessctl pavucontrol \
    ttf-jetbrains-mono-nerd noto-fonts noto-fonts-emoji \
    neovim docker docker-compose ripgrep fd btop tmux firefox

echo "[5/7] Membuat fstab..."
genfstab -U /mnt >> /mnt/etc/fstab

echo "[6/7] Menyalin file setup & dotfiles ke /home/$USERNAME/arch-setup..."
mkdir -p /mnt/root/arch-setup
cp -r "$SCRIPT_DIR"/. /mnt/root/arch-setup/

echo "[7/7] Mengkonfigurasi sistem di dalam chroot..."
USERNAME="$USERNAME" USER_PASS="$USER_PASS" HOSTNAME="$HOSTNAME" TIMEZONE="$TIMEZONE" \
arch-chroot /mnt /bin/bash -euo pipefail <<'EOF'
# Timezone & Clock
ln -sf "/usr/share/zoneinfo/${TIMEZONE}" /etc/localtime
hwclock --systohc

# Locale
sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf

# Hostname
echo "${HOSTNAME}" > /etc/hostname
cat <<HOSTS > /etc/hosts
127.0.0.1   localhost
::1         localhost
127.0.1.1   ${HOSTNAME}.localdomain ${HOSTNAME}
HOSTS

# Pastikan modul btrfs ada di initramfs (termasuk fallback)
sed -i 's/^MODULES=()/MODULES=(btrfs)/' /etc/mkinitcpio.conf
mkinitcpio -P

# zram (penting untuk RAM 8GB)
cat <<ZRAM > /etc/systemd/zram-generator.conf
[zram0]
zram-size = ram
compression-algorithm = zstd
ZRAM

# User & Sudo
useradd -m -G wheel,docker -s /usr/bin/zsh "${USERNAME}"
printf 'root:%s\n' "${USER_PASS}" | chpasswd
printf '%s:%s\n' "${USERNAME}" "${USER_PASS}" | chpasswd
echo "%wheel ALL=(ALL:ALL) ALL" > /etc/sudoers.d/wheel
chmod 440 /etc/sudoers.d/wheel

# Default .zshrc agar tidak muncul wizard saat login pertama
cat <<'ZSHRC' > "/home/${USERNAME}/.zshrc"
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_DUPS

autoload -Uz compinit && compinit
PS1='%F{blue}%n@%m%f %F{cyan}%~%f %# '
ZSHRC
chown "${USERNAME}:${USERNAME}" "/home/${USERNAME}/.zshrc"

# Salin arch-setup ke home user
cp -r /root/arch-setup "/home/${USERNAME}/arch-setup"
chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}/arch-setup"
rm -rf /root/arch-setup

# Snapper setup untuk Btrfs root
umount /.snapshots
rmdir /.snapshots
snapper --no-dbus -c root create-config /
btrfs subvolume delete /.snapshots
mkdir /.snapshots
mount -a
chown :wheel /.snapshots
chmod 750 /.snapshots
sed -i 's/^ALLOW_GROUPS=""/ALLOW_GROUPS="wheel"/' /etc/snapper/configs/root
sed -i 's/^TIMELINE_LIMIT_HOURLY="10"/TIMELINE_LIMIT_HOURLY="5"/' /etc/snapper/configs/root
sed -i 's/^TIMELINE_LIMIT_DAILY="10"/TIMELINE_LIMIT_DAILY="7"/' /etc/snapper/configs/root
sed -i 's/^TIMELINE_LIMIT_MONTHLY="10"/TIMELINE_LIMIT_MONTHLY="0"/' /etc/snapper/configs/root
sed -i 's/^TIMELINE_LIMIT_YEARLY="10"/TIMELINE_LIMIT_YEARLY="0"/' /etc/snapper/configs/root

# GRUB install
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB
grub-mkconfig -o /boot/grub/grub.cfg

# Firewall (ufw) & Reflector config
ufw default deny incoming
ufw default allow outgoing
ufw --force enable

mkdir -p /etc/xdg/reflector
cat <<REFLECTOR > /etc/xdg/reflector/reflector.conf
--save /etc/pacman.d/mirrorlist
--protocol https
--country Singapore,Indonesia
--latest 10
--sort rate
REFLECTOR

# Enable services
systemctl enable NetworkManager
systemctl enable bluetooth
systemctl enable sddm
systemctl enable docker
systemctl enable thermald
systemctl enable power-profiles-daemon
systemctl enable systemd-timesyncd
systemctl enable ufw
systemctl enable paccache.timer
systemctl enable reflector.timer
systemctl enable grub-btrfsd
systemctl enable snapper-timeline.timer
systemctl enable snapper-cleanup.timer
EOF

echo ""
echo "============================================================"
echo "  INSTALASI DASAR SELESAI!"
echo "============================================================"
echo "Langkah selanjutnya:"
echo "1. Ketik: umount -R /mnt && reboot"
echo "2. Cabut USB installer saat layar mati."
echo "3. Login dengan user '${USERNAME}'."
echo "4. Buka terminal (Super + Q) lalu jalankan:"
echo "   cd ~/arch-setup && ./post-install.sh"
echo "============================================================"
