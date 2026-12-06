#!/usr/bin/env bash
# 为 mise 及已安装的 CLI 工具生成 zsh 自动补全脚本到 ~/.local/share/zsh/site-functions
set -euo pipefail

export PATH="$HOME/.local/share/mise/shims:$HOME/.local/bin:$PATH"

COMP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/site-functions"
mkdir -p "$COMP_DIR"

# 安全生成补全脚本：先写临时文件且非空才覆盖目标，避免命令失败留下空文件
gen_comp() {
    local name="$1"
    shift
    local out="$COMP_DIR/_${name}"
    local tmp
    tmp=$(mktemp)
    if "$@" >"$tmp" 2>/dev/null && [[ -s "$tmp" ]]; then
        mv "$tmp" "$out"
        echo "  [ok] _${name}"
    else
        rm -f "$tmp"
        echo "  [skip] _${name}"
    fi
}

echo "生成 zsh 自动补全脚本 -> $COMP_DIR"

command -v mise >/dev/null 2>&1 && gen_comp mise mise completion zsh
command -v uv >/dev/null 2>&1 && gen_comp uv uv generate-shell-completion zsh
command -v gh >/dev/null 2>&1 && gen_comp gh gh completion -s zsh
command -v pnpm >/dev/null 2>&1 && gen_comp pnpm pnpm completion zsh
command -v starship >/dev/null 2>&1 && gen_comp starship starship completions zsh
command -v atuin >/dev/null 2>&1 && gen_comp atuin atuin gen-completions --shell zsh
command -v rg >/dev/null 2>&1 && gen_comp rg rg --generate complete-zsh
command -v fd >/dev/null 2>&1 && gen_comp fd fd --gen-completions zsh
command -v bat >/dev/null 2>&1 && gen_comp bat bat --completion zsh
command -v delta >/dev/null 2>&1 && gen_comp delta delta --generate-completion zsh

# 清理旧补全缓存，确保下次启动 zsh 立即重新索引
rm -f "$HOME"/.zcompdump*
