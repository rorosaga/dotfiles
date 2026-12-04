#!/usr/bin/env bash
# Set up a machine from this repo. Safe to run again at any time.
#
#   ./install.sh            core packages, oh-my-zsh, herdr, Claude Code, configs
#   ./install.sh --full     also everything in packages/Brewfile.full (macOS)
#   ./install.sh --minimal  configs only: installs nothing
set -euo pipefail

DOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE="core"
case "${1:-}" in
  --full) MODE="full" ;;
  --minimal) MODE="minimal" ;;
  "") ;;
  *) echo "usage: install.sh [--full|--minimal]" >&2; exit 1 ;;
esac

OS="$(uname -s)"
say()  { printf '\n==> %s\n' "$*"; }
note() { printf '  %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

# --- packages ----------------------------------------------------------------
install_packages_mac() {
  if ! have brew; then
    say "Installing Homebrew"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [ -x "$b" ] && eval "$("$b" shellenv)" && break
  done
  say "Installing core packages (packages/Brewfile)"
  brew bundle --file="$DOT/packages/Brewfile" --no-upgrade || note "some packages failed; see above"
  if [ "$MODE" = "full" ]; then
    say "Installing everything from the main Mac (packages/Brewfile.full)"
    brew bundle --file="$DOT/packages/Brewfile.full" --no-upgrade || note "some entries failed; see above"
  fi
}

install_packages_linux() {
  if ! have apt-get; then
    note "no apt-get here; install the packages in packages/apt.txt by hand"
    return 0
  fi
  say "Installing core packages (packages/apt.txt)"
  sudo apt-get update -qq
  local pkg missing=""
  while IFS= read -r pkg; do
    case "$pkg" in ""|\#*) continue ;; esac
    if sudo apt-get install -y -qq "$pkg" >/dev/null 2>&1; then
      note "ok       $pkg"
    else
      missing="$missing $pkg"
    fi
  done < "$DOT/packages/apt.txt"
  [ -n "$missing" ] && note "not available from apt, install by hand:$missing"
  return 0
}

install_shell() {
  have git || { note "git missing; skipped oh-my-zsh"; return 0; }
  say "Setting up oh-my-zsh"
  local omz="$HOME/.oh-my-zsh" name
  [ -d "$omz" ] || git clone -q --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$omz"
  for name in zsh-autosuggestions zsh-syntax-highlighting; do
    [ -d "$omz/custom/plugins/$name" ] ||
      git clone -q --depth=1 "https://github.com/zsh-users/$name.git" "$omz/custom/plugins/$name"
  done
  note "oh-my-zsh and plugins in place"
}

install_herdr() {
  have herdr && return 0
  [ -x "$HOME/.local/bin/herdr" ] && return 0
  say "Installing herdr"
  curl -fsSL https://herdr.dev/install.sh | sh || note "herdr install failed; run it by hand later"
}

install_claude() {
  have claude && return 0
  [ -x "$HOME/.local/bin/claude" ] && return 0
  say "Installing Claude Code"
  curl -fsSL https://claude.ai/install.sh | bash || note "Claude Code install failed; run it by hand later"
}

if [ "$MODE" != "minimal" ]; then
  case "$OS" in
    Darwin) install_packages_mac ;;
    Linux) install_packages_linux ;;
    *) note "unknown system $OS: skipping packages" ;;
  esac
  install_shell
  install_herdr
  install_claude
fi

# --- configs and settings ----------------------------------------------------
say "Configs"
"$DOT/bin/dot" link
"$DOT/bin/dot" claude-settings

mkdir -p "$HOME/.local/bin"
ln -sf "$DOT/bin/dot" "$HOME/.local/bin/dot"

# The tracked .gitconfig names the Homebrew path of gh; point Linux at its own.
if [ "$OS" = "Linux" ] && have gh && [ ! -f "$HOME/.gitconfig.local" ]; then
  gh_path="$(command -v gh)"
  cat > "$HOME/.gitconfig.local" <<EOF
[credential "https://github.com"]
	helper =
	helper = !$gh_path auth git-credential
[credential "https://gist.github.com"]
	helper =
	helper = !$gh_path auth git-credential
EOF
  note "wrote ~/.gitconfig.local (gh credential helper for this machine)"
fi

say "Done"
if have zsh && [ "$(basename "${SHELL:-}")" != "zsh" ]; then
  note "zsh is not your login shell yet: chsh -s $(command -v zsh)"
fi
note "open a new terminal to load the shell config"
note "'dot status' shows what is in place; 'dot help' lists the commands"
