export EDITOR="nvim"
os=$(uname)

# If you come from bash you might have to change your $PATH.
export PATH=$HOME/bin:/usr/local/bin:$PATH
export PATH=$HOME/.local/bin:$PATH
export PATH=$HOME/go/bin:$PATH
export PATH=$HOME/.cargo/bin:$PATH
COMPOSER_BIN="$HOME/.config/composer/vendor/bin"
[ -d "$COMPOSER_BIN" ] && export PATH="$COMPOSER_BIN":$PATH

#phpenv
export PHPENV_ROOT="$HOME/.local/apps/phpenv"
[ -d "$PHPENV_ROOT" ] && export PATH="$PHPENV_ROOT/shims:$PATH"
[ -s phpenv ] && eval "$(phpenv init -)"
# makes sure to compile libararies
export PHP_CONFIGURE_OPTIONS="--with-sodium --with-tidy --with-xsl --with-zip --with-pdo-mysql --with-mysqli"

# GOlang
export CGO_ENABLED=1 # required for building cgo packages
export PATH=$PATH:/usr/local/go/bin
export GPG_TTY=$(tty)

## nvm
export NVM_DIR="$([ -z "${XDG_CONFIG_HOME-}" ] && printf %s "${HOME}/.nvm" || printf %s "${XDG_CONFIG_HOME}/nvm")"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh" # This loads nvm
## end nvm


#direnv
command -v direnv > /dev/null  && eval "$(direnv hook zsh)"

starship --version &> /dev/null
if [ $? -eq 0 ]; then
    eval "$(starship init zsh)"
fi

# color output ls
alias ls="ls --color=always"
alias sqlf="sql-formatter-cli --config '{\"tabWidth\": 4}'"
alias src="source ~/.zshrc"

# restart bluetooth
alias rbt="sudo /etc/init.d/bluetooth restart"

# reload bluetooth kernel module, in case when bluetooth won't turn on any more
# In most cases rbt is enough
alias rkbt="sudo modprobe -r btusb && sudo modprobe btusb"

## tmux shortcuts
alias dot="~/scripts/dot.sh"
alias notes="~/scripts/notes.sh"

## docker aliases
# pick running containers with fzf (tab to multi-select) and stop them
dockstop() {
    docker container ls | fzf --multi --header-lines=1 | awk '{print $1}' | xargs -r docker container stop
}
alias ds='sudo systemctl restart docker && sudo systemctl daemon-reload && echo "docker restarted.."'

# nvim stuff
# LSP cache clear
alias lcc='rm ~/.local/state/nvim/lsp.log && echo "cleared LSP log"';

# open mobility foler with streching excercises
alias books='xdg-open ~/Documents/Ebooks';

# syncthing
alias startsync='~/scripts/syncthing.sh'
alias opensync='syncthing --browser-only'
alias timer='pomodoro start --duration 60 && watch -n0 pomodoro status'

alias hetznersshroot='ssh root@204.168.253.196'
# alias hetznerssh='ssh dmitri@2a01:4f9:c014:7ad6::1'
alias hetznerssh='ssh dmitri@204.168.253.196'

alias myip='curl checkip.amazonaws.com'
# random useful stuff
alias last_downloaded_file="ls -t ~/Downloads | head -n 1 | xargs -I {} echo '$HOME/Downloads/{}'"

# optional config (-s check if file not empty)
[ -s "$HOME/goodlord-config/zsh" ] && source "$HOME/goodlord-config/zsh"
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# opencode
export PATH=/home/dmitri/.opencode/bin:$PATH

#fzf
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh


# ─── Bastion (Goodlord) ─────────────────────────────────────────────
BASTION_DEFAULT=green

prod() {
  case "${1:-$BASTION_DEFAULT}" in
    --legacy|legacy) ssossh EngineersProductionAccountAccess bastion-prod bash ;;
    --green|green)   ssossh EngineersProductionAccountAccess bastion-green zsh prod ;;
    *)               ssossh EngineersProductionAccountAccess bastion-green zsh prod ;;
  esac
}

support() {
  case "${1:-$BASTION_DEFAULT}" in
    --legacy|legacy) ssossh EngineersProductionAccountAccess bastion-support bash ;;
    --green|green)   ssossh EngineersProductionAccountAccess bastion-green zsh support ;;
    *)               ssossh EngineersProductionAccountAccess bastion-green zsh support ;;
  esac
}

demo() {
  case "${1:-$BASTION_DEFAULT}" in
    --legacy|legacy) ssossh EngineersProductionAccountAccess bastion-prod bash ;;
    --green|green)   ssossh EngineersProductionAccountAccess bastion-green zsh demo ;;
    *)               ssossh EngineersProductionAccountAccess bastion-green zsh demo ;;
  esac
}

staging() {
  case "${1:-$BASTION_DEFAULT}" in
    --legacy|legacy) ssossh EngineersStagingAccountAccess bastion-staging bash ;;
    --green|green)   ssossh EngineersStagingAccountAccess bastion-green zsh staging ;;
    *)               ssossh EngineersStagingAccountAccess bastion-green zsh staging ;;
  esac
}

qa() {
  case "${1:-$BASTION_DEFAULT}" in
    --legacy|legacy) ssossh EngineersStagingAccountAccess bastion-staging bash ;;
    --green|green)   ssossh EngineersStagingAccountAccess bastion-green zsh qa ;;
    *)               ssossh EngineersStagingAccountAccess bastion-green zsh qa ;;
  esac
}

ssossh() {
  local profile="$1" host="$2" rshell="$3" kubectx_context="${4:-}"
  if ! aws sts get-caller-identity --profile "$profile" &>/dev/null; then
    aws sso login --profile "$profile"
  fi
  local env_vars
  env_vars="$(aws configure export-credentials --profile "$profile" --format env-no-export | tr '\n' ' ')"
  if [ -n "$kubectx_context" ]; then
    ssh -t "$host" "$env_vars ZDOTDIR=~/.kube-contexts/$kubectx_context $rshell -l"
  else
    ssh -t "$host" "$env_vars" "$rshell" -l
  fi
}
# ─── End Bastion ─────────────────────────────────────────────────────
