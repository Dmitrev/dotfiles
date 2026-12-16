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

`scripts/scripts/install.sh` (Arch) installs the base packages, sets zsh as the
shell, installs `tree-sitter-cli` and stows the main packages.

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
