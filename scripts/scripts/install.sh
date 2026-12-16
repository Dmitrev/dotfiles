#!/usr/bin/env bash
# Set up a fresh machine with these dotfiles. Supports Arch and Ubuntu.
# Safe to re-run: each step skips what is already installed.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(realpath "$0")")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
BIN_DIR="$HOME/.local/bin"
APPS_DIR="$HOME/.local/apps"
export PATH="$BIN_DIR:$HOME/.cargo/bin:$PATH"

step() { printf '\n==> %s\n' "$*"; }
have() { command -v "$1" > /dev/null 2>&1; }

detect_distro() {
    # shellcheck disable=SC1091
    . /etc/os-release
    case " ${ID:-} ${ID_LIKE:-} " in
        *" arch "*)   echo arch ;;
        *" ubuntu "*) echo ubuntu ;;
        *)            echo "unsupported" ;;
    esac
}

###########################################################################
# Arch
###########################################################################

install_arch() {
    step "pacman packages"
    local packages=(
        git
        curl
        unzip
        vim
        tmux
        zsh
        stow
        ripgrep
        fd
        fzf
        direnv
        kitty
        starship
        syncthing
        nodejs
        npm
        go
        rustup
        clang            # tree-sitter-cli and treesitter parsers
        base-devel
        ttc-iosevka
        ttf-nerd-fonts-symbols
    )
    sudo pacman -Syu --needed --noconfirm "${packages[@]}"

    step "paru (AUR helper)"
    if have paru; then
        echo "paru already installed"
    else
        local build_dir
        build_dir="$(mktemp -d)"
        git clone https://aur.archlinux.org/paru-bin.git "$build_dir/paru-bin"
        (cd "$build_dir/paru-bin" && makepkg -si --noconfirm)
        rm -rf "$build_dir"
    fi

    step "Neovim nightly (AUR; vim.pack needs 0.12+)"
    paru -S --needed --noconfirm neovim-nightly

    step "syncthing (systemd user service)"
    systemctl --user enable --now syncthing.service
}

###########################################################################
# Ubuntu
###########################################################################

install_ubuntu() {
    step "apt packages"
    local packages=(
        git
        curl
        unzip
        vim
        tmux
        zsh
        stow
        ripgrep
        fd-find
        fzf
        direnv
        fontconfig
        nodejs
        npm
        golang-go
        rustup
        clang            # tree-sitter-cli and treesitter parsers
        build-essential
    )
    sudo apt update
    sudo apt install -y "${packages[@]}"

    # Ubuntu ships fd as `fdfind`
    ln -sf "$(command -v fdfind)" "$BIN_DIR/fd"

    step "Neovim nightly (built from source; Ubuntu's package is too old for vim.pack)"
    if have nvim; then
        echo "nvim already installed: $(nvim --version | head -1)"
    else
        bash "$SCRIPT_DIR/update-neovim.sh"
    fi

    step "kitty"
    if have kitty; then
        echo "kitty already installed"
    else
        bash "$SCRIPT_DIR/install-kitty.sh"
        ln -sf "$APPS_DIR/kitty.app/bin/kitty" "$BIN_DIR/kitty"
        ln -sf "$APPS_DIR/kitty.app/bin/kitten" "$BIN_DIR/kitten"
    fi

    step "starship"
    if have starship; then
        echo "starship already installed"
    else
        bash "$SCRIPT_DIR/install-starship.sh"
    fi

    step "syncthing (started at login by the autostart package)"
    if have syncthing; then
        echo "syncthing already installed"
    else
        bash "$SCRIPT_DIR/install-syncthing.sh"
    fi

    step "Symbols Nerd Font (used by kitty's symbol_map)"
    local font_dir="$HOME/.local/share/fonts/NerdFontsSymbolsOnly"
    if [[ -d "$font_dir" ]]; then
        echo "already installed"
    else
        mkdir -p "$font_dir"
        curl -fsSL -o /tmp/NerdFontsSymbolsOnly.zip \
            https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.zip
        unzip -oq /tmp/NerdFontsSymbolsOnly.zip -d "$font_dir"
        fc-cache -f
    fi
}

###########################################################################
# Shared
###########################################################################

DISTRO="$(detect_distro)"
if [[ "$DISTRO" == "unsupported" ]]; then
    echo "Unsupported distro: only Arch and Ubuntu are handled." >&2
    exit 1
fi
echo "Detected: $DISTRO"

mkdir -p "$BIN_DIR" "$APPS_DIR"
"install_$DISTRO"

step "Rust toolchain and tree-sitter-cli"
rustup toolchain list | grep -q stable || rustup default stable
have tree-sitter || CC=clang cargo install --locked tree-sitter-cli

step "tmux plugin manager"
TPM_DIR="$HOME/.tmux/plugins/tpm"
if [[ -d "$TPM_DIR" ]]; then
    echo "TPM already installed"
else
    git clone https://github.com/tmux-plugins/tpm "$TPM_DIR"
fi
echo "Inside tmux, press prefix + I to install the plugins."

step "Default shell"
ZSH_PATH="$(command -v zsh)"
if [[ "$SHELL" != "$ZSH_PATH" ]]; then
    chsh -s "$ZSH_PATH"
    echo "Default shell changed to zsh. Log out and back in."
else
    echo "zsh is already the default shell"
fi

step "Linking dotfiles with stow"
STOW_PACKAGES=(zsh nvim kitty tmux scripts pomodoro phpactor fontconfig)
# On Ubuntu syncthing is started by an autostart entry; Arch uses systemd instead
[[ "$DISTRO" == "ubuntu" ]] && STOW_PACKAGES+=(autostart)

cd "$DOTFILES_DIR"
for package in "${STOW_PACKAGES[@]}"; do
    stow -R "$package"
done
stow -R --dotfiles git

echo
echo "Berkeley Mono is a paid font: install it into ~/.local/share/fonts by hand."
echo "Done. Start nvim once to install its plugins."
