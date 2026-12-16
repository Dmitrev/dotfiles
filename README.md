# dotfiles

Personal config, managed with [GNU Stow](https://www.gnu.org/software/stow/).

## How it works

Each top-level folder is a stow *package*. Inside it, files sit at their path
relative to `$HOME`:

```
<package>/path/relative/to/home/file.conf
```

For example `nvim/.config/nvim/init.lua` becomes `~/.config/nvim/init.lua`.

Run stow from the repo root: stow treats the current directory as the
package directory and its parent (`~`) as the target.

```sh
stow nvim        # link a package
stow -R nvim     # relink (after adding or removing files)
stow -D nvim     # unlink
```

The `git` package names its files `dot-gitconfig` etc., so it needs
`--dotfiles`:

```sh
stow --dotfiles git
```

## Setting up a new machine

`scripts/scripts/install.sh` works on Arch and Ubuntu (and distros based on
them). It detects which one it's on and installs the packages, Neovim
(`neovim-nightly` from the AUR on Arch, built from source on Ubuntu), kitty,
starship, syncthing, the Symbols Nerd Font and TPM, sets zsh as the shell and
stows the main packages. It skips anything already installed, so it's safe to
re-run.

To update Neovim on Ubuntu, run `~/scripts/update-neovim.sh` (nightly by
default; pass `stable` or a tag like `v0.12.5` for something else). Each build
gets its own folder in `~/.local/apps/neovim-dist/`, and the last 3 are kept
for rolling back.

Syncthing starts differently per distro: a systemd user service on Arch, and
the `autostart` package on Ubuntu.

Clone with submodules, since `goodlord-config` is one:

```sh
git clone --recurse-submodules <repo> ~/dotfiles
```

### tmux plugins

Plugins live in `~/.config/tmux/plugins/` and are not tracked. Install TPM,
then press `prefix + I` inside tmux to install the rest:

```sh
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
```

### Neovim

Plugins are managed by Neovim's built-in package manager (`:h vim.pack`,
needs Neovim 0.12+), set up in `nvim/.config/nvim/lua/dmitri/pack.lua`. They
install on first start at the revisions pinned in
`nvim/.config/nvim/nvim-pack-lock.json`.

- Update: `:packupdate`, review, then `:write` to confirm.
- Remove: delete the spec from `pack.lua`, then `:packdel <name>`.

See `nvim/.config/nvim/README.md` for external dependencies.
