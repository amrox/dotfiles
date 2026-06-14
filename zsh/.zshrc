# Interactive shell init. See zsh/README.md in the dotfiles repo
# for the file-type model and cross-platform strategy.

# Profiling — uncomment top + bottom together to measure startup
#zmodload zsh/zprof

# Keymap — force emacs. zsh otherwise picks vi when $EDITOR/$VISUAL contains
# "vi" as a substring, which matches "nvim" and breaks Ctrl-A/Ctrl-E.
bindkey -e

# History
HISTSIZE=10000
SAVEHIST=10000
HISTFILE="$HOME/.zsh_history"
# Up-arrow is zsh-native (atuin init uses --disable-up-arrow), so a new
# shell loads full history at startup and scrolls back through it.
# SHARE_HISTORY stays off so other live terminals don't bleed into this
# session's up-arrow; INC_APPEND_HISTORY writes each command out
# immediately, so freshly opened shells still pick up the full history.
setopt HIST_IGNORE_ALL_DUPS HIST_REDUCE_BLANKS INC_APPEND_HISTORY

# Completion init — needed before antidote loads OMZ plugins (e.g. gitfast)
# that source bash completions and call `complete`.
autoload -Uz compinit && compinit
autoload -U +X bashcompinit && bashcompinit

# Plugins via antidote
source ~/.zsh/antidote/antidote.zsh
antidote load ~/.zsh_plugins.txt

# Aliases — git
alias gsub="git submodule update --init --recursive"
alias gdmerged='git branch --merged | egrep -v "(^\*|master|dev)" | xargs git branch -d ; git remote prune origin'
alias gcountall="git rev-list --all --count"

# Aliases — misc
alias whatismyip="dig +short myip.opendns.com @resolver1.opendns.com"
alias whitespace="sed 's/ /·/g;s/\t/￫/g;s/\r/§/g;s/\$/¶/g'"
# Kill stale mosh-server processes, preserving the current session.
# Heuristic: the newest mosh-server is the one we're connected through.
moshclean() {
  local current others
  current=$(pgrep -u "$USER" -n mosh-server)
  others=$(pgrep -u "$USER" mosh-server | grep -v "^${current}$")
  if [ -z "$others" ]; then
    echo "no stale mosh-server processes"
    return 0
  fi
  echo "killing: $(echo $others | tr '\n' ' ')"
  echo "$others" | xargs kill
}
command -v bat &>/dev/null && alias cat='bat'

# Tool integrations — only run if the binary is present, so the same rc works
# on machines where these aren't installed yet.
command -v mise     &>/dev/null && eval "$(mise activate zsh)"
command -v atuin    &>/dev/null && eval "$(atuin init zsh --disable-up-arrow)"
command -v starship &>/dev/null && eval "$(starship init zsh)"

# Colorize ls — detect flavor (GNU vs BSD) so this works on Linux, macOS,
# and macOS-with-coreutils. `ls --version` succeeds on GNU, errors on BSD.
if ls --version >/dev/null 2>&1; then
  alias ls='ls --color=auto'
else
  export CLICOLOR=1
  export LSCOLORS=exfxcxdxbxegedabagacad  # Solarized
fi
alias ll='ls -lah'

# tmux: terminfo for tmux-256color isn't always present; downgrade to a name
# every system has.
if [[ "$TERM" == "tmux-256color" ]]; then
  export TERM=screen-256color
fi

# Claude CLI: opt out of its DO_NOT_TRACK respect (we don't set DO_NOT_TRACK
# globally for that purpose, but if something upstream sets it, drop it for
# claude only).
claude() {
  env -u DO_NOT_TRACK claude "$@"
}

# OS-specific
if [[ "$OSTYPE" == darwin* ]]; then
  [[ -e "$HOME/.iterm2_shell_integration.zsh" ]] && source "$HOME/.iterm2_shell_integration.zsh"
  alias love="/Applications/love.app/Contents/MacOS/love"
fi

# Clear $TMUX inside iTerm2 -CC tabs (et socket) so commands targeting the
# default tmux socket (e.g. amux) don't get blocked by the nesting guard.
# Safe — different servers.
if [[ "$TMUX" == *"/et,"* ]]; then
  unset TMUX
fi

# Fix tmux pane stuck at wrong size (e.g. after amux mobile resize).
# No args: fix current window. "tfix all": fix all amux sessions.
tfix() {
  if [ "$1" = "all" ]; then
    tmux list-sessions -F '#{session_name}' 2>/dev/null | grep '^amux-' | while read s; do
      tmux resize-window -A -t "$s" 2>/dev/null
      tmux set-option -w -u -t "$s" window-size 2>/dev/null
    done
    echo "Fixed all amux sessions"
  else
    tmux resize-window -A && tmux set-option -w -u window-size
  fi
}

# Local overrides
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

## End profiling
#zprof
#zmodload -u zsh/zprof
