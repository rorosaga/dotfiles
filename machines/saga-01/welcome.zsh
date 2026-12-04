# welcome dog (only on interactive login shells, not inside tmux / scp)
if [[ -o interactive && -z "$TMUX" && -z "$SAGA_WELCOMED" ]]; then
  export SAGA_WELCOMED=1
  ~/.local/bin/saga-welcome
  # Until the first command runs, draw the banner again when the window changes
  # width, e.g. a session opened on the Mac and then on the phone.
  _saga_cols=$COLUMNS
  TRAPWINCH() {
    (( COLUMNS == _saga_cols )) && return
    _saga_cols=$COLUMNS
    zle && zle -I
    clear
    ~/.local/bin/saga-welcome
  }
  _saga_banner_done() {
    unfunction TRAPWINCH 2>/dev/null
    add-zsh-hook -d preexec _saga_banner_done
  }
  autoload -Uz add-zsh-hook && add-zsh-hook preexec _saga_banner_done
fi
