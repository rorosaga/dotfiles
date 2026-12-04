# dotfiles

My terminal and tool setup, replicated on any Mac or Linux box with one command.

<p align="center">
  <img src="assets/saga-dog.png" width="240" alt="The dog that greets every login on saga-01, drawn in terminal blocks">
</p>

## New machine

**macOS**

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" \
  && eval "$(/opt/homebrew/bin/brew shellenv)" && brew install gh \
  && gh auth login && gh repo clone rorosaga/dotfiles ~/dotfiles && ~/dotfiles/install.sh
```

**Linux (Ubuntu/Debian)**

```sh
sudo apt install -y gh git && gh auth login \
  && gh repo clone rorosaga/dotfiles ~/dotfiles && ~/dotfiles/install.sh
```

If `gh` is already logged in, it is just:

```sh
gh repo clone rorosaga/dotfiles ~/dotfiles && ~/dotfiles/install.sh
```

The installer is safe to run again. Anything it replaces is moved to
`~/.dotfiles-backup/<timestamp>/` first.

| Command | Installs |
|---|---|
| `./install.sh` | Core packages, oh-my-zsh with autosuggestions and syntax highlighting, herdr, Claude Code, configs |
| `./install.sh --full` | The above plus everything in `packages/Brewfile.full` (macOS) |
| `./install.sh --minimal` | Configs only, installs nothing. Use on shared machines. |

## What is in here

| Path | What it is |
|---|---|
| `home/` | Mirrors `$HOME`. Every file is symlinked into place, so editing `~/.zshrc` edits the repo. |
| `dirlinks.txt` | Directories under `home/` that are linked whole instead of file by file. |
| `packages/Brewfile` | Core terminal tools for macOS. |
| `packages/Brewfile.full` | Snapshot of everything Homebrew has on the primary Mac. |
| `packages/apt.txt` | Core tools for Linux. |
| `templates/claude-settings.json` | `~/.claude/settings.json` from the primary Mac. Copied, not linked, because Claude Code rewrites it. Entries that point at programs a machine lacks are left out there. |
| `bin/dot` | The helper. `dot help` lists everything. |
| `home/.claude/local-plugins/` | My Claude Code mods. `footer-status` puts the context meter, the weekly limit and a click-to-copy `/rc` on the footer. |
| `home/.config/rex/` | Rex config (`init.lua`) and the Glacier theme file. `dot rex` applies the rest. |
| `machines/saga-01/` | The welcome screen of my home server. Copied by hand, not linked. |

Machine-specific and private settings go in untracked files that the tracked
ones load: `~/.zshrc.local`, `~/.gitconfig.local` and `~/.ssh/config.local`
(lab and work hosts).

## Daily use

```sh
dot status          # what is linked and what changed
dot sync            # commit and push
dot update          # pull and re-link
dot rex             # set up Rex (theme, padding, text size, agent skill)
```

To track another config file, move it to the same path under `home/` and run
`dot link`.

The **primary machine** has the marker file `~/.config/dotfiles/primary`. Only
there does `dot sync` also refresh `Brewfile.full` and the Claude settings
template, so a secondary machine cannot overwrite them by accident.

## Rex

Rex reads `~/.config/rex/init.lua` (linked from here), but keeps its look in the
app's own settings. `dot rex` applies it through the app:

- the Glacier theme, the same one Ghostty uses (`theme = Glacier` in its config)
- 10 px pane padding and 10 pt text
- the agent skill and session hook, with session naming off so named sessions
  keep their names

Turn on Remote Control in Rex > Settings > General first, or the app refuses.
Rex for iOS takes the theme by hand: Settings > Themes > New Theme > Paste
Ghostty Theme, with the contents of `home/.config/rex/themes/Glacier`.

## Claude Code mods

`home/.claude/local-plugins/` is a local marketplace, linked into `~/.claude` as
one folder. Link the whole folder, never a plugin inside it: Claude Code
refuses a plugin whose files resolve outside its marketplace folder, and the
mod then silently stops loading. `claude plugin list` shows whether it loaded.

## saga-01 welcome screen

`machines/saga-01/` holds the login banner of my home server: the dog above next
to a status card (uptime, memory, disk, containers, links to the dashboards).
It picks a layout from the window size, so it also fits a phone, and draws
again when the window changes width until the first command runs.

| File | Goes to |
|---|---|
| `saga-welcome` | `~/.local/bin/saga-welcome` |
| `dog.ans`, `dog-40.ans`, `dog-30.ans` | `~/.local/share/saga/` (60, 40 and 30 columns wide) |
| `welcome.zsh` | pasted into `~/.zshrc` |
| `resize-art.py` | makes another size: `python3 resize-art.py dog.ans dog-20.ans 20` |

## Not managed here

Secrets of any kind: no `.env` files, API keys or SSH private keys are stored
here, and `.gitignore` blocks the usual file names. Logins (`gh`, `gcloud`,
Claude) are done per machine. Apps installed outside Homebrew are not installed
either: Rex, the Herdr desktop app, herdr-core, bun, deno, pnpm, moshi and the
harness tools.
