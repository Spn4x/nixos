# ~/.zshrc

# --- Oh My Zsh ---
export ZSH="$HOME/.oh-my-zsh"
export ZSH_AUTOSUGGEST_USE_ASYNC=1
ZSH_THEME="minimal"

plugins=(
  git
  zsh-autosuggestions
  zsh-syntax-highlighting
)

# Guarded so Zsh doesn't throw errors if Oh My Zsh isn't installed yet on a fresh machine
[[ -f "$ZSH/oh-my-zsh.sh" ]] && source "$ZSH/oh-my-zsh.sh"

# --- History ---
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_SAVE_NO_DUPS
setopt HIST_REDUCE_BLANKS

# --- Environment & PATH ---
export QT_QPA_PLATFORM=wayland
export QT_QPA_PLATFORMTHEME=qt6ct

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.config/emacs/bin:$PATH"

# --- Aliases ---
alias xampp='(sleep 0.5 && xdg-open "http://0.0.0.0:8080/pma/" &) && php -S 0.0.0.0:8080 -t "$HOME/phpP"'

# --- Tool Completions ---
[[ -f "$HOME/.config/.dart-cli-completion/zsh-config.zsh" ]] && source "$HOME/.config/.dart-cli-completion/zsh-config.zsh"

# --- Kitty Live Reload ---
if [[ -n "$KITTY_PID" ]] && pgrep -x "kitty" > /dev/null; then
  killall -SIGUSR1 kitty 2>/dev/null
fi