#!/usr/bin/env bash
# Build and install Neovim from source (Ubuntu: build deps come from apt).
#
# Usage: update-neovim.sh [nightly|stable|<tag>]     default: nightly
#
# Each build goes into its own folder under ~/.local/apps/neovim-dist/, and
# ~/.local/bin/nvim points at it through the `current` symlink. To roll back:
#   ln -sfn ~/.local/apps/neovim-dist/<older-version> ~/.local/apps/neovim-dist/current
set -euo pipefail

REF="${1:-nightly}"
KEEP_VERSIONS=3
# Neovim's bundled libghostty-vt needs Zig 0.17.x (see BUILD.md), newer than Ubuntu's package
ZIG_VERSION="0.17.1"

BIN_DIR="$HOME/.local/bin"
APPS_DIR="$HOME/.local/apps"
SRC_DIR="$APPS_DIR/neovim"
DIST_DIR="$APPS_DIR/neovim-dist"
CURRENT_LINK="$DIST_DIR/current"
NVIM_LINK="$BIN_DIR/nvim"
LEGACY_INSTALL_DIR="$SRC_DIR/nvim-dist" # where older versions of this script installed to

mkdir -p "$BIN_DIR" "$DIST_DIR"

# Download Zig into ~/.local/apps/zig/<version> if needed, and put it on PATH for this build
ensure_zig() {
    local zig_dir="$APPS_DIR/zig/$ZIG_VERSION"
    if [[ ! -x "$zig_dir/zig" ]]; then
        echo "Installing Zig $ZIG_VERSION..."
        local arch tarball shasum tmp
        arch="$(uname -m)-linux"
        read -r tarball shasum < <(
            curl -fsSL https://ziglang.org/download/index.json | python3 -c '
import json, sys
release = json.load(sys.stdin)[sys.argv[1]][sys.argv[2]]
print(release["tarball"], release["shasum"])' "$ZIG_VERSION" "$arch"
        )
        tmp="$(mktemp -d)"
        curl -fsSL -o "$tmp/zig.tar.xz" "$tarball"
        echo "$shasum  $tmp/zig.tar.xz" | sha256sum --check --quiet
        mkdir -p "$zig_dir"
        tar -xJf "$tmp/zig.tar.xz" -C "$zig_dir" --strip-components=1
        rm -rf "$tmp"
    fi
    export PATH="$zig_dir:$PATH"
}

# Build dependencies: only call apt (and sudo) when something is missing
BUILD_DEPS=(git ninja-build gettext cmake curl build-essential)
missing=()
for dep in "${BUILD_DEPS[@]}"; do
    dpkg -s "$dep" > /dev/null 2>&1 || missing+=("$dep")
done
if (( ${#missing[@]} )); then
    echo "Installing build dependencies: ${missing[*]}"
    sudo apt-get install -y "${missing[@]}"
fi

if [[ ! -d "$SRC_DIR/.git" ]]; then
    git clone --depth 1 https://github.com/neovim/neovim.git "$SRC_DIR"
fi
cd "$SRC_DIR"

# --force because the nightly and stable tags move
git fetch --depth 1 --force origin "refs/tags/$REF:refs/tags/$REF"
git checkout --quiet --detach "refs/tags/$REF"

VERSION="$REF-$(git rev-parse --short HEAD)"
TARGET="$DIST_DIR/$VERSION"

if [[ -x "$TARGET/bin/nvim" ]]; then
    echo "$VERSION is already built."
else
    ensure_zig
    # Bundled deps (libghostty-vt) are unpacked inside this checkout. Stop their
    # `git describe` from finding the Neovim repo: ghostty's build panics when
    # it sees a tag like "nightly" instead of its own vX.Y.Z.
    export GIT_CEILING_DIRECTORIES="$SRC_DIR/.deps"

    echo "Building Neovim $VERSION..."
    make distclean
    make CMAKE_BUILD_TYPE=RelWithDebInfo

    # Install to a temporary folder first, so a failed install never becomes current
    rm -rf "$TARGET.partial"
    make CMAKE_INSTALL_PREFIX="$TARGET.partial" install
    "$TARGET.partial/bin/nvim" --version > /dev/null
    mv "$TARGET.partial" "$TARGET"
fi

ln -sfn "$TARGET" "$CURRENT_LINK"
ln -sfn "$CURRENT_LINK/bin/nvim" "$NVIM_LINK"

# Old installs went inside the source checkout; remove that once we've switched away
if [[ -d "$LEGACY_INSTALL_DIR" ]]; then
    echo "Removing old install at $LEGACY_INSTALL_DIR"
    rm -rf "$LEGACY_INSTALL_DIR"
fi

# Keep the newest few builds for rollback; never delete the current one
mapfile -t old_versions < <(
    find "$DIST_DIR" -mindepth 1 -maxdepth 1 -type d ! -name '*.partial' -printf '%T@ %p\n' \
        | sort -rn | cut -d' ' -f2- | tail -n +$((KEEP_VERSIONS + 1))
)
for dir in "${old_versions[@]}"; do
    [[ "$(realpath "$dir")" == "$(realpath "$CURRENT_LINK")" ]] && continue
    echo "Removing old build $(basename "$dir")"
    rm -rf "$dir"
done

"$NVIM_LINK" --version | head -1
