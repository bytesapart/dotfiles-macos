# PowerShell 7 profile - port of .zshrc (Catppuccin Mocha).
# Args-taking aliases must be functions; Set-Alias only for arg-less shims.

# --- fzf (verbatim colours from .zshrc) ---
$env:FZF_DEFAULT_OPTS = "--color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8 --color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc --color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 --color=selected-bg:#45475a --layout=reverse --border=rounded --height=45%"
$env:FZF_DEFAULT_COMMAND = "fd --type f --hidden --exclude .git"
$env:FZF_CTRL_T_COMMAND = $env:FZF_DEFAULT_COMMAND
$env:FZF_ALT_C_COMMAND = "fd --type d --hidden --exclude .git"
$env:FZF_CTRL_T_OPTS = "--preview 'bat --color=always --style=numbers --line-range=:300 {}'"
$env:FZF_ALT_C_OPTS = "--preview 'eza --tree --level=2 --icons=auto --color=always {}'"
if (Get-Command fzf -ErrorAction SilentlyContinue) {
    try { Invoke-Expression (fzf --pwsh 2>$null | Out-String) } catch {
        if (Get-Module -ListAvailable PSFzf) { Import-Module PSFzf; Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r' }
    }
}

# --- eza / bat (remove built-in aliases first or they shadow) ---
Remove-Alias ls, cat -Force -ErrorAction SilentlyContinue
function ls   { eza --icons=auto --group-directories-first @args }
function ll   { eza -l --icons=auto --group-directories-first --git @args }
function la   { eza -la --icons=auto --group-directories-first --git @args }
function lt   { eza --tree --level=2 --icons=auto --group-directories-first @args }
function tree { eza --tree --icons=auto --group-directories-first @args }
function cat  { bat --paging=never @args }
function lg   { lazygit @args }
function ff   { fastfetch @args }
function home { Set-Location ~ }
function ..   { Set-Location .. }
Set-Alias x Exit-PSSession

# --- git (from .zshrc; delta guidance below) ---
function add    { git add @args }
function commit { git commit @args }
function pull   { git pull @args }
function push   { git push @args }
function stat   { git status @args }
function gdiff  { git diff HEAD @args }
function vdiff  { git difftool HEAD @args }
function log    { git log --color --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit @args }
function g      { lazygit @args }
# delta (optional, not in .zshrc): pretty diffs on demand, or set globally:
#   git config --global core.pager delta
#   git config --global interactive.diffFilter "delta --color-only"
function gdiff-delta { git diff HEAD @args | delta }

$env:STARSHIP_CONFIG = "$HOME\.config\starship.toml"

# --- prompt + cd (init last; guarded so a stale PATH never errors) ---
if (Get-Command starship -ErrorAction SilentlyContinue) { Invoke-Expression (& starship init powershell) }
if (Get-Command zoxide -ErrorAction SilentlyContinue) { Invoke-Expression (& { (zoxide init powershell --cmd cd | Out-String) }) }

# --- greeting: interactive terminals only ---
if ([Environment]::UserInteractive -and -not $env:VSCODE_PID) { try { fastfetch 2>$null } catch {} }
