typeset -U PATH path FPATH fpath   # no duplicate entries
export XDG_CONFIG_HOME="$HOME/.config"
: ${HOMEBREW_PREFIX:=${${commands[brew]:h:h}:-/opt/homebrew}}

# Color Scheme (Catppuccin Mocha)
export BLACK=0xff11111b
export WHITE=0xffcdd6f4
export RED=0xfff38ba8
export GREEN=0xffa6e3a1
export BLUE=0xff89b4fa
export YELLOW=0xfff9e2af
export ORANGE=0xfffab387
export MAGENTA=0xffcba6f7
export GREY=0xff7f849c
export TRANSPARENT=0x00000000
export BG0=0xff1e1e2e
export BG1=0xff313244
export BG2=0xff45475a

# rustup writes ~/.cargo/env; Homebrew's rust does not, so fall back to the bin dir
if [[ -f "$HOME/.cargo/env" ]]; then
  source "$HOME/.cargo/env"
else
  export PATH="$HOME/.cargo/bin:$PATH"
fi

# Only load conda into path but dont actually use the bloat that comes with it
export PATH="$HOME/miniforge3/bin:/usr/local/anaconda3/bin:$PATH:$HOMEBREW_PREFIX/opt/llvm/bin"
export NNN_TMPFILE="$HOME/.config/nnn/.lastd"
export NNN_OPTS="AdHoU"
export NNN_FCOLORS='c1e2272e006033f7c6d6abc4'
export EDITOR=${commands[hx]:-vi}
export VISUAL=$EDITOR

# The dotfiles in $HOME are the work tree of a bare repository
alias cfg="git --git-dir=$HOME/dotfiles/ --work-tree=$HOME"

# Claude Code and other agents read this file in a shell without a prompt and
# keep what it defines. Paths and settings are all they need: below, `cd` jumps
# to a similar directory when the one asked for does not exist, and `cat`,
# `stat` and `log` are other programs than a script expects.
[[ -o interactive ]] || return 0

# _cached <tool> <command>: source what <command> prints, but run it only once
# per installed version of <tool>. Saves starting several programs per shell.
# (Named after the resolved path, which has the version in it for Homebrew:
# bottles keep their build date, so comparing dates alone misses upgrades.)
function _cached () {
  local bin=${commands[$1]:A} dir=${XDG_CACHE_HOME:-$HOME/.cache}/zsh
  [[ -n $bin ]] || return 1
  local file=$dir/$1${bin//\//-}.zsh
  if [[ ! -s $file || $bin -nt $file || $HOME/.zshrc -nt $file ]]; then
    mkdir -p $dir
    if eval "$2" >| $file.$$ && [[ -s $file.$$ ]]; then
      rm -f $dir/$1-*.zsh(N)
      mv -f $file.$$ $file
    else
      rm -f $file.$$
      return 1
    fi
  fi
  source $file
}

# Aliases for common dirs
alias home="cd ~"

# System Aliases
alias ..="cd .."
alias x="exit"

# Git Aliases
alias add="git add"
alias commit="git commit"
alias pull="git pull"
alias stat="git status"
alias gdiff="git diff HEAD"
alias vdiff="git difftool HEAD"
alias log="git log --color --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit"
alias push="git push"
alias g="lazygit"

alias ssh="TERM=xterm-256color ssh"

alias n="nnn"
function nnn () {
  command nnn "$@"

  if [ -f "$NNN_TMPFILE" ]; then
          . "$NNN_TMPFILE"
  fi
}

# kill <name>... force-kills processes by exact name; PIDs, signals/flags and
# %jobs go to the normal kill
function kill () {
  local arg found ret=0
  local -a pids
  if (( $# == 0 )); then
    builtin kill
    return
  fi
  for arg in "$@"; do
    if [[ "$arg" == (-*|%*|<->) ]]; then
      builtin kill "$@"
      return
    fi
  done
  for arg in "$@"; do
    if found=$(pgrep -x -- "$arg"); then
      pids+=(${(f)found})
    else
      echo "kill: no process named '$arg'" >&2
      ret=1
    fi
  done
  if (( $#pids )); then
    builtin kill -KILL $pids || ret=1
  fi
  return $ret
}

function suyabai () {
  SHA256=$(shasum -a 256 /opt/homebrew/bin/yabai | awk "{print \$1;}")
  if [ -f "/private/etc/sudoers.d/yabai" ]; then
    sudo sed -i '' -e 's/sha256:[[:alnum:]]*/sha256:'${SHA256}'/' /private/etc/sudoers.d/yabai
  else
    echo "sudoers file does not exist yet"
  fi
}

# --- terminal rice ---
# completion: colored, menu-selectable, case-insensitive
_cached vivid 'print -r -- "export LS_COLORS=${(qq)$(vivid generate catppuccin-mocha)}"'
# Homebrew's completions (gh, fd, rg, bat, eza, ...). Rebuilding the index is
# slow, so only do it when a completion directory changed since the last time.
fpath=($HOMEBREW_PREFIX/share/zsh/site-functions $fpath)
autoload -Uz compinit
() {
  local dump=$HOME/.zcompdump dir
  for dir in $fpath; do
    if [[ $dir -nt $dump || $HOME/.zshrc -nt $dump ]]; then
      rm -f $dump
      compinit -d $dump
      return
    fi
  done
  compinit -C -d $dump
}
zstyle ':completion:*' menu select  # without fzf-tab, see below
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# history
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
# (without EXTENDED_HISTORY, closing a terminal rewrites the file without the time
# stamps by which the other open ones find what is new)
setopt SHARE_HISTORY EXTENDED_HISTORY HIST_IGNORE_DUPS HIST_IGNORE_SPACE HIST_FIND_NO_DUPS HIST_REDUCE_BLANKS
# A command with a key or password written out in it can be recalled in this
# terminal but is not saved to the file. (KEY=$OTHER and KEY=$(...) are saved)
function _keep_secrets_out () {
  local known='(^|[^[:alnum:]_-])(sk-|gh[pousr]_|github_pat_|hf_|xox[abeoprs]-|glpat-|npm_|rpa_|pypi-|AIza|AKIA|ASIA)[[:alnum:]_-]{16,}'
  local header='authorization: *[a-z]+ +[^][$`<>{}"[:space:]]{6,}'
  local value='(^|[^[:alnum:]_])[[:alnum:]_-]*(key|token|secret|password|passwd)=["'\'']?[^]["'\''$`<>{}[:space:]]{6,}'
  [[ $1 =~ $known || ${1:l} =~ $header || ${1:l} =~ $value ]] && return 2
  return 0
}
autoload -Uz add-zsh-hook
add-zsh-hook zshaddhistory _keep_secrets_out
# Up/Down search history for what is already typed ("git" + Up: git commands)
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search '^[OB' down-line-or-beginning-search

# prettier commands (all Catppuccin Mocha; themes in .config/eza, .config/bat)
alias ls='eza --icons=auto --group-directories-first'
alias ll='eza -l --icons=auto --group-directories-first --git'
alias la='eza -la --icons=auto --group-directories-first --git'
alias lt='eza --tree --level=2 --icons=auto --group-directories-first'
alias tree='eza --tree --icons=auto --group-directories-first'
alias cat='bat --paging=never'
alias lg='lazygit'
alias ff='fastfetch'

# After `cd` and the like, show what is in the new directory, at most a dozen
# lines. Not when the line does more than that (cd x && make).
# To turn it off: CD_LISTING=0
_cd_from=
function _cd_listing_before () {
  _cd_from=
  [[ $1 == *[$';&|\n']* ]] || _cd_from=$PWD
}
function _cd_listing_after () {
  local from=$_cd_from
  _cd_from=
  [[ -n $from && $from != $PWD && ${CD_LISTING:-1} != 0 ]] || return 0
  local -a items lines
  items=(*(N))
  if (( $#items > 1000 )); then
    print -P "%F{8}$#items items%f"
    return 0
  fi
  lines=(${(f)"$(eza --grid --width $COLUMNS --icons=always --color=always --group-directories-first 2>/dev/null)"})
  if (( $#lines > 12 )); then
    print -rl -- $lines[1,11]
    print -P "%F{8}… $#items items in all, ls shows them%f"
  elif (( $#lines )); then
    print -rl -- $lines
  fi
  return 0
}
autoload -Uz add-zsh-hook
add-zsh-hook preexec _cd_listing_before
add-zsh-hook precmd _cd_listing_after

# fzf with fd as the backend (Ctrl-T files, Ctrl-R history, Alt-C dirs)
export FZF_DEFAULT_OPTS="--color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8 --color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc --color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 --color=selected-bg:#45475a --layout=reverse --border=rounded --height=45%"
export FZF_DEFAULT_COMMAND="fd --type f --hidden --exclude .git"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND="fd --type d --hidden --exclude .git"
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:300 {} 2>/dev/null || eza --tree --level=2 --icons=auto --color=always {}'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --icons=auto --color=always {}'"
_cached fzf 'fzf --zsh'

# colored man pages via bat
export MANPAGER="sh -c 'col -bx | bat --language=man --plain'"
export MANROFFOPT="-c"

# prompt, smart cd (after compinit, or `cd <Tab>` is not completed), then the
# plugins last, since they wrap every key binding defined before them
_cached starship 'starship init zsh --print-full-init'
_cached zoxide 'zoxide init --cmd cd zsh'
# Tab: completions as a searchable list, with a preview of files and directories
# (< and > switch between groups). Before the plugins that wrap key bindings.
if [[ -r $HOMEBREW_PREFIX/opt/fzf-tab/share/fzf-tab/fzf-tab.zsh ]]; then
  source $HOMEBREW_PREFIX/opt/fzf-tab/share/fzf-tab/fzf-tab.zsh
  zstyle ':completion:*' menu no
  zstyle ':completion:*:descriptions' format '[%d]'
  zstyle ':fzf-tab:*' use-fzf-default-opts yes
  zstyle ':fzf-tab:*' switch-group '<' '>'
  zstyle ':fzf-tab:*' fzf-pad 4         # the border and the input line
  zstyle ':fzf-tab:*' fzf-min-height 12
  zstyle ':fzf-tab:complete:(cd|ls|ll|la|lt|tree|eza|cat|bat|less|hx|vi|vim|nvim|open|cp|mv|rm):*' fzf-preview \
    'if [[ -d $realpath ]]; then eza --tree --level=1 --icons=always --color=always $realpath; elif [[ -f $realpath ]]; then bat --color=always --style=numbers --line-range=:200 $realpath; fi 2>/dev/null'
fi
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#6c7086"
ZSH_AUTOSUGGEST_MANUAL_REBIND=1   # bind once instead of before every prompt
source $HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source $HOMEBREW_PREFIX/share/zsh-fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh

# greeting in fresh interactive terminals
[[ -o interactive && -t 1 ]] && fastfetch 2>/dev/null
