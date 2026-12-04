# ~/.zshrc: tracked in ~/dotfiles (home/.zshrc), shared by every machine.
# Anything that belongs to one machine only goes in ~/.zshrc.local (untracked).

_have() { command -v "$1" >/dev/null 2>&1; }
_prepend() { [ -d "$1" ] && export PATH="$1:$PATH"; }

# --- oh-my-zsh ---------------------------------------------------------------
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="lukerandall"
plugins=(git zsh-autosuggestions zsh-syntax-highlighting)
[ -f "$ZSH/oh-my-zsh.sh" ] && source "$ZSH/oh-my-zsh.sh"

# --- navigation and aliases --------------------------------------------------
if _have zoxide; then
  eval "$(zoxide init zsh)"
  alias cd="z"
fi
_have lsd && alias ls="lsd"
_have lazygit && alias lg="lazygit"

alias claude-home="CLAUDE_CONFIG_DIR=~/.claude-home claude"
alias claude-work="CLAUDE_CONFIG_DIR=~/.claude-work claude"

# saga-01 homelab (Tailscale). `saga` = shell, `sc` = attach/create the main tmux session
alias saga='ssh saga-01'
alias sc='ssh -t saga-01 "tmux new -As main"'

# --- languages and toolchains ------------------------------------------------
_prepend /opt/homebrew/opt/ruby/bin

# Conda loads on first use: its setup cost about 290 ms in every new shell.
# Running `conda init` adds its own block back; `conda init --reverse` removes it.
for _conda in /opt/miniconda3/bin/conda "$HOME/miniconda3/bin/conda"; do
  if [ -x "$_conda" ]; then
    _CONDA_EXE="$_conda"
    conda() {
      unfunction conda
      eval "$("$_CONDA_EXE" shell.zsh hook)"
      conda "$@"
    }
    break
  fi
done
unset _conda

# Google Cloud SDK (PATH and completion)
[ -f "$HOME/Downloads/google-cloud-sdk/path.zsh.inc" ] && . "$HOME/Downloads/google-cloud-sdk/path.zsh.inc"
[ -f "$HOME/Downloads/google-cloud-sdk/completion.zsh.inc" ] && . "$HOME/Downloads/google-cloud-sdk/completion.zsh.inc"

_prepend "$HOME/.antigravity/antigravity/bin"
[ -f "$HOME/.deno/env" ] && . "$HOME/.deno/env"
export PATH="$HOME/.local/bin:$PATH"

# Java and Android
if [ -d /opt/homebrew/opt/openjdk@17 ]; then
  export PATH="/opt/homebrew/opt/openjdk@17/bin:$PATH"
  export JAVA_HOME="/opt/homebrew/opt/openjdk@17"
fi
if [ -d "$HOME/Library/Android/sdk" ]; then
  export ANDROID_HOME="$HOME/Library/Android/sdk"
  export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$PATH"
fi

# bun
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"
if [ -d "$HOME/.bun" ]; then
  export BUN_INSTALL="$HOME/.bun"
  export PATH="$BUN_INSTALL/bin:$PATH"
fi

_prepend "$HOME/.bcode/bin"
export PATH="$HOME/.local/bin:$PATH"

# Unity CLI
[ -f "$HOME/.unity/env" ] && . "$HOME/.unity/env"

# --- this machine only -------------------------------------------------------
unfunction _have _prepend
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"
