# ===========================================================================
# 跨平台 ZSH 初始化配置（macOS & Linux，基于 mise，无 Homebrew 依赖）
# ===========================================================================

# ---------------------------------------------------------------------------
# 语言与编码
# ---------------------------------------------------------------------------
export LANG=en_US.UTF-8
if [[ "$OSTYPE" == darwin* ]]; then
    export LC_CTYPE=zh_CN.UTF-8
elif command -v locale >/dev/null 2>&1 && locale -a 2>/dev/null | grep -qiE '^zh_CN\.(utf8|utf-8)$'; then
    export LC_CTYPE=zh_CN.UTF-8
fi

# ---------------------------------------------------------------------------
# PATH 与 mise 激活（必须先于工具存在性检查和补全）
# ---------------------------------------------------------------------------
export PATH="$HOME/.local/bin:$HOME/go/bin:$PATH"

if [[ -x "$HOME/.local/bin/mise" ]]; then
    eval "$("$HOME/.local/bin/mise" activate zsh)"
elif command -v mise >/dev/null 2>&1; then
    eval "$(mise activate zsh)"
fi

# ---------------------------------------------------------------------------
# 外观与环境变量
# ---------------------------------------------------------------------------
export BAT_THEME="Dracula"

# ---------------------------------------------------------------------------
# 本地代理探测（Surge：127.0.0.1:6152 / 6153）
# ---------------------------------------------------------------------------
proxy_on() {
    export http_proxy=http://127.0.0.1:6152
    export https_proxy=http://127.0.0.1:6152
    export all_proxy=socks5://127.0.0.1:6153
    export no_proxy=localhost,127.0.0.1,.ts.net,100.64.0.0/10
}
proxy_off() {
    unset http_proxy https_proxy all_proxy no_proxy
}
if command -v nc >/dev/null 2>&1; then
    if [[ "$OSTYPE" == darwin* ]]; then
        nc -z -G 1 127.0.0.1 6152 >/dev/null 2>&1 && proxy_on
    else
        nc -z -w 1 127.0.0.1 6152 >/dev/null 2>&1 && proxy_on
    fi
fi

# ---------------------------------------------------------------------------
# ZSH 基础行为与历史记录
# ---------------------------------------------------------------------------
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=10000
setopt hist_ignore_dups hist_ignore_space hist_verify share_history extended_history
setopt auto_cd auto_pushd pushd_ignore_dups
bindkey -e

# ---------------------------------------------------------------------------
# 常用别名与工具函数
# ---------------------------------------------------------------------------
alias reload='exec zsh'

# AI CLI 快捷别名
command -v claude >/dev/null 2>&1 && {
    alias claude='claude --allow-dangerously-skip-permissions'
    alias ccc='claude --continue'
    alias ccr='claude --resume'
    alias ccf='claude --continue --fork-session'
    alias ccw='claude --worktree'
    alias ccp='claude -p'
}
command -v agy >/dev/null 2>&1 && alias agy='agy --dangerously-skip-permissions'

# 现代 CLI 别名（存在性守卫）
if command -v eza >/dev/null 2>&1; then
    alias ls='eza --icons --group-directories-first'
    alias ll='eza -lah --icons --group-directories-first --git'
    alias lt='eza --tree --icons --level=2'
fi

if command -v bat >/dev/null 2>&1; then
    alias cat='bat --style=plain'
    alias less='bat --paging=always'
fi

# Git 高频别名
alias g='git'
alias gst='git status'
alias gss='git status -s'
alias ga='git add'
alias gaa='git add --all'
alias gc='git commit -v'
alias gcm='git commit -m'
alias gco='git checkout'
alias gcb='git checkout -b'
alias gb='git branch'
alias gd='git diff'
alias gds='git diff --staged'
alias gl='git pull'
alias gp='git push'
alias gf='git fetch'
alias glog='git log --oneline --graph --decorate'

# 跨平台剪贴板辅助
_copy_stdin() {
    if command -v pbcopy >/dev/null 2>&1; then
        pbcopy
    elif command -v wl-copy >/dev/null 2>&1; then
        wl-copy
    elif command -v xclip >/dev/null 2>&1; then
        xclip -selection clipboard
    elif command -v xsel >/dev/null 2>&1; then
        xsel --clipboard --input
    else
        echo "未找到剪贴板工具 (pbcopy/wl-copy/xclip/xsel)" >&2
        return 1
    fi
}
copypath() { local f="${1:-.}"; printf '%s' "${f:a}" | _copy_stdin; }
copyfile() { [[ -f "$1" ]] && _copy_stdin < "$1"; }

# ---------------------------------------------------------------------------
# 自动补全系统（compinit + zsh-completions + site-functions）
# ---------------------------------------------------------------------------
ZSH_DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/zsh"
ZSH_PLUGIN_DIR="$ZSH_DATA_DIR/plugins"

# 将自定义补全目录与 zsh-completions 加入 fpath（必须在 compinit 之前）
[[ -d "$ZSH_DATA_DIR/site-functions" ]] && fpath=("$ZSH_DATA_DIR/site-functions" $fpath)
[[ -d "$ZSH_PLUGIN_DIR/zsh-completions/src" ]] && fpath=("$ZSH_PLUGIN_DIR/zsh-completions/src" $fpath)

autoload -Uz compinit
# 局部启用 extended_glob 以支持 (#qN.mh+24) 缓存判断（超过 24h 才重建）
() {
    setopt local_options extended_glob
    if [[ -n ~/.zcompdump(#qN.mh+24) ]]; then
        compinit
    else
        compinit -C
    fi
}

# 补全样式：大小写不敏感、菜单选择、分组标题与彩色列表
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*'
zstyle ':completion:*' menu select
zstyle ':completion:*:descriptions' format '%F{yellow}-- %d --%f'
zstyle ':completion:*:warnings' format '%F{red}-- 无匹配项 --%f'
zstyle ':completion:*' group-name ''
[[ -n "${LS_COLORS:-}" ]] && zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# ---------------------------------------------------------------------------
# 现代工具初始化（需在 compinit 之后、syntax-highlighting 之前）
# ---------------------------------------------------------------------------
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"
command -v fzf >/dev/null 2>&1 && eval "$(fzf --zsh)"
command -v atuin >/dev/null 2>&1 && eval "$(atuin init zsh)"
command -v direnv >/dev/null 2>&1 && eval "$(direnv hook zsh)"

# ---------------------------------------------------------------------------
# ZSH 交互插件（autosuggestions + syntax-highlighting 放末尾）
# ---------------------------------------------------------------------------
[[ -f "$ZSH_PLUGIN_DIR/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && \
    source "$ZSH_PLUGIN_DIR/zsh-autosuggestions/zsh-autosuggestions.zsh"

[[ -f "$ZSH_PLUGIN_DIR/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && \
    source "$ZSH_PLUGIN_DIR/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

# ---------------------------------------------------------------------------
# Prompt（Starship 放最后）
# ---------------------------------------------------------------------------
[[ "${TERM:-}" != "dumb" ]] && command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"
