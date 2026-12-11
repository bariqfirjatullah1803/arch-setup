<img src="assets/icon.svg" width="64" height="64" alt="">

# Arch Linux Reproducible Setup

Setup otomatis Arch Linux yang disesuaikan untuk laptop ini (**Intel Core i5-1235U**, **RAM 8 GB**, **Intel Iris Xe Graphics**, **NVMe 476.9 GB**, **UEFI**).

## Apa Saja yang Didapat?

* **Hyprland + KDE Plasma Minimal:** Kamu punya 2 pilihan tampilan di layar login (SDDM) — **Hyprland** (tiling minimalis berbasis keyboard) dan **Plasma (Wayland)** (desktop lengkap ala Windows tanpa aplikasi bawaan yang berlebihan).
* **Btrfs + Snapper:** Sistem file dengan fitur **snapshot otomatis**. Setiap kali update sistem (`pacman` / `yay`), snapshot dibuat otomatis.
* **GRUB + `grub-btrfs`:** Menu boot awal yang terintegrasi dengan snapshot Snapper—jika update bermasalah, kamu bisa *rollback* langsung dari menu boot.
* **zram:** Kompresi RAM agar RAM 8 GB tetap lancar saat menjalankan VS Code, Docker, dan browser bersamaan.
* **Coding & Daily Tools:** `git`, `neovim`, `docker`, `docker-compose`, `visual-studio-code-bin` (via `yay`), `firefox`, `ripgrep`, `fd`, `btop`, `tmux`, `kitty`, `thunar`.

---

## Cara Install (Dari Awal)

> [!CAUTION]
> Script `install-arch.sh` akan **menghapus seluruh isi SSD (`/dev/nvme0n1`)**, termasuk Windows dan Ubuntu yang ada sekarang. Pastikan semua data penting sudah di-backup sebelum memulai!

1. **Backup Data, SSH (via `rclone`), & Siapkan USB Installer:**
   * Backup semua data penting dari Windows & Ubuntu sebelum menghapus disk.
   * Backup seluruh isi `~/.ssh` (`config` & semua private key) ke Google Drive (`gdrive:`) dengan `rclone`:
     ```bash
     rclone copy ~/.ssh gdrive:bariq-Modern-14-C12M/ssh/ --exclude "agent/**" --exclude "environment-*"
     ```
   * Download ISO Arch Linux resmi dari [archlinux.org/download](https://archlinux.org/download/).
   * Buat bootable USB menggunakan **Ventoy** atau **BalenaEtcher**.
2. **Boot ke Arch Live ISO (Mode UEFI):**
   * Masuk ke Boot Menu laptop (`F11` / `F12` / `Esc`) → pilih USB Arch Linux.
   * Hubungkan ke Wi-Fi menggunakan `iwctl`:
     ```bash
     iwctl
     station wlan0 connect "NAMA_WIFI_KAMU"
     exit
     ```
   * Pastikan koneksi internet aktif (`ping -c 3 archlinux.org`).
3. **Clone Repo & Jalankan Installer:**
   * Install `git` di Live ISO lalu clone repository ini:
     ```bash
     pacman -Sy --noconfirm git
     git clone https://github.com/bariqfirjatullah1803/arch-setup.git
     cd arch-setup
     ```
   * Jalankan installer:
     ```bash
     chmod +x install-arch.sh post-install.sh install-caelestia.sh
     ./install-arch.sh
     ```
   * Ketik `YES` saat diminta konfirmasi, masukkan username & password, lalu tunggu hingga selesai.
4. **Reboot & Post-Install:**
   * Jalankan `umount -R /mnt && reboot`, lalu cabut USB.
   * Di layar login **SDDM**, pilih **Hyprland** (atau **Plasma (Wayland)**) lalu login.
   * Tekan **`Super + Q`** (tombol Windows + Q) untuk membuka terminal, lalu jalankan:
     ```bash
     cd ~/arch-setup
     ./post-install.sh
     ```
   * Jika belum terhubung Wi-Fi, skrip otomatis membuka `nmtui` terlebih dahulu.
   * **Restore SSH, `~/Documents`, Config AI (Claude/Antigravity), `~/.t3/projects`, & `~/Codings` dari `rclone`:**
     ```bash
     sudo pacman -S --needed rclone
     rclone config   # buat remote 'gdrive' (Google Drive)

     # Restore SSH
     mkdir -p ~/.ssh
     rclone copy gdrive:bariq-Modern-14-C12M/ssh/ ~/.ssh/
     chmod 700 ~/.ssh && chmod 600 ~/.ssh/*
     chmod 644 ~/.ssh/*.pub ~/.ssh/known_hosts* 2>/dev/null || true

     # Restore ~/Documents
     rclone copy gdrive:bariq-Modern-14-C12M/Documents/ ~/Documents/

     # Restore config Claude, Antigravity, MCP, skills, & memory
     rclone cat gdrive:bariq-Modern-14-C12M/ai-configs-backup.tar.gz | tar -xzf - -C ~

     # Restore project T3 (~/.t3/projects)
     rclone cat gdrive:bariq-Modern-14-C12M/t3-projects-backup.tar.gz | tar -xzf - -C ~

     # Restore ~/Codings (stream langsung & ekstrak ke ~)
     rclone cat gdrive:bariq-Modern-14-C12M/codings-backup.tar.gz | tar -xzf - -C ~
     ```
   * Reboot sekali lagi agar modul `msi-ec` (`fanboost`, `fanmode`, `fanstatus`) aktif penuh.

5. **(Opsional) Pasang Tampilan Caelestia:**
   * Jika ingin tampilan Hyprland yang lebih modern/estetik dengan **Caelestia**, jalankan setelah `post-install.sh` selesai dan reboot:
     ```bash
     cd ~/arch-setup
     chmod +x install-caelestia.sh
     ./install-caelestia.sh
     ```
   * Skrip ini otomatis membuat snapshot Snapper terlebih dahulu sebelum memasang Caelestia, jadi kamu bisa *rollback* dari menu GRUB kapan saja jika ingin kembali.

---

## Shortcut Dasar Hyprland (`Super` = Tombol Windows)

| Shortcut | Fungsi |
| :--- | :--- |
| `Super + Q` atau `Super + Enter` | Buka Terminal (`kitty`) |
| `Super + Space` | Buka Menu Aplikasi (`wofi`) |
| `Super + E` | Buka File Manager (`thunar`) |
| `Super + B` | Buka Browser (`firefox`) |
| `Super + C` | Tutup jendela aktif |
| `Super + F` | Fullscreen |
| `Super + V` | Mode mengambang (*floating*) |
| `Super + 1..9` | Pindah ke Workspace 1–9 |
| `Super + Shift + 1..9` | Pindahkan jendela ke Workspace 1–9 |
| `Print` | Screenshot area ke clipboard |
| `Super + Alt + L` | Kunci layar (`hyprlock`) |
| `Super + M` | Keluar dari Hyprland |
