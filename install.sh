#!/bin/bash

# Simplified HyDe-like Installer for Arch Linux
# Installs Hyprland, SDDM, Waybar, Nautilus, Neovim (LazyVim), Zed, and more.

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

log() {
    echo -e "${BLUE}[INSTALLER]${NC} $1"
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check for yay
if ! command -v yay &> /dev/null; then
    error "yay is not installed. Please install yay (AUR helper) first."
    exit 1
fi

log "Starting installation..."

# 1. Base Packages
log "Installing base packages..."
PACKAGES=(
    hyprland
    sddm
    waybar
    dunst
    rofi
    swww
    xdg-desktop-portal-hyprland
    kitty
    nautilus
    neovim
    ttf-jetbrains-mono-nerd
    noto-fonts-emoji
    polkit-gnome
    qt5-wayland
    qt6-wayland
    brightnessctl
    pamixer
    jq
    slurp
    grim
    wl-clipboard
)

# Zed editor (check if binary exists in AUR, otherwise fallback)
PACKAGES+=(zed-preview-bin)

yay -S --noconfirm --needed "${PACKAGES[@]}"
success "Base packages installed."

# 2. GPU Configuration
log "Detecting GPU..."
GPU_VENDOR=$(lspci -k | grep -A 2 -E "(VGA|3D)" | grep -i 'kernel driver in use' | awk '{print $5}' | head -n 1)

if [[ "$GPU_VENDOR" == "nvidia" ]]; then
    log "Nvidia GPU detected."
    yay -S --noconfirm --needed nvidia-dkms nvidia-utils egl-wayland
    
    echo -e "\n${RED}IMPORTANT FOR NVIDIA USERS:${NC}"
    echo "Please add 'nvidia_drm.modeset=1' to your kernel parameters in your bootloader configuration (GRUB/systemd-boot)."
    echo "Example for GRUB: Edit /etc/default/grub, add to GRUB_CMDLINE_LINUX_DEFAULT, then run sudo grub-mkconfig -o /boot/grub/grub.cfg"
    read -p "Press Enter to acknowledge..."
elif [[ "$GPU_VENDOR" == "amdgpu" ]]; then
    log "AMD GPU detected."
    yay -S --noconfirm --needed mesa lib32-mesa vulkan-radeon lib32-vulkan-radeon
elif [[ "$GPU_VENDOR" == "i915" ]]; then
    log "Intel GPU detected."
    yay -S --noconfirm --needed mesa lib32-mesa vulkan-intel lib32-vulkan-intel
else
    log "Unknown or generic GPU driver: $GPU_VENDOR. Installing mesa as fallback."
    yay -S --noconfirm --needed mesa
fi
success "GPU drivers installed."

# 3. LazyVim Setup
log "Setting up LazyVim..."
if [ -d "$HOME/.config/nvim" ]; then
    log "Backing up existing nvim config to ~/.config/nvim.bak"
    mv "$HOME/.config/nvim" "$HOME/.config/nvim.bak"
fi

git clone https://github.com/LazyVim/starter "$HOME/.config/nvim"
rm -rf "$HOME/.config/nvim/.git"
success "LazyVim setup complete."

# 4. Copy Dotfiles
log "Copying configuration files..."
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

# Ensure directories exist
mkdir -p "$HOME/.config/hypr"
mkdir -p "$HOME/.config/waybar"
mkdir -p "$HOME/.config/kitty"
mkdir -p "$HOME/.config/rofi"
mkdir -p "$HOME/.config/dunst"

# Copy configs (assuming they are in a 'dotfiles' folder relative to this script)
if [ -d "$SCRIPT_DIR/dotfiles" ]; then
    cp -r "$SCRIPT_DIR/dotfiles/hypr/"* "$HOME/.config/hypr/"
    cp -r "$SCRIPT_DIR/dotfiles/waybar/"* "$HOME/.config/waybar/"
    cp -r "$SCRIPT_DIR/dotfiles/kitty/"* "$HOME/.config/kitty/"
    # Add other configs as needed
    success "Dotfiles copied."
else
    error "dotfiles directory not found in $SCRIPT_DIR. Skipping config copy."
fi

# 5. Enable Services
log "Enabling SDDM..."
sudo systemctl enable sddm
success "SDDM enabled."

log "Installation complete! Please reboot your system."
