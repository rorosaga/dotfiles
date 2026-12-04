# ~/.zshenv: tracked in ~/dotfiles (home/.zshenv).
# Non-interactive shells (`ssh host cmd`, the herdr iOS app) read only this file,
# so ~/.local/bin has to be on PATH here for them to find herdr, claude and dot.
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
