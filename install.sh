#!/usr/bin/env bash
# 跨平台（macOS / Linux）一键初始化脚本：mise + 必要 CLI + zsh 插件 + 自动补全
set -euo pipefail

DEVENV_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE="install"
if [[ "${1:-}" == "--update" ]]; then
    MODE="update"
fi

echo "==> 检查基础依赖..."
for cmd in curl git zsh; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "错误：缺少必要命令 '$cmd'，请先通过系统包管理器安装（如 apt/dnf/pacman）。" >&2
        exit 1
    fi
done

# 若当前环境未设置代理且本机 Surge 端口可达，则自动启用代理加速 GitHub 下载
if [[ -z "${http_proxy:-}" ]] && command -v nc >/dev/null 2>&1; then
    nc_ok=false
    if [[ "$(uname -s)" == "Darwin" ]]; then
        nc -z -G 1 127.0.0.1 6152 >/dev/null 2>&1 && nc_ok=true
    else
        nc -z -w 1 127.0.0.1 6152 >/dev/null 2>&1 && nc_ok=true
    fi
    if [[ "$nc_ok" == "true" ]]; then
        export http_proxy=http://127.0.0.1:6152
        export https_proxy=http://127.0.0.1:6152
        export all_proxy=socks5://127.0.0.1:6153
        export no_proxy=localhost,127.0.0.1,.ts.net,100.64.0.0/10
        echo "==> 检测到本地代理 127.0.0.1:6152，已自动启用"
    fi
fi

echo "==> 检查并安装 mise..."
export PATH="$HOME/.local/bin:$PATH"
if ! command -v mise >/dev/null 2>&1; then
    curl -fsSL https://mise.run | sh
fi
MISE_BIN="$(command -v mise)"

link_file() {
    local src="$1"
    local dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [[ -L "$dst" ]]; then
        ln -sf "$src" "$dst"
    elif [[ -e "$dst" ]]; then
        mv "$dst" "${dst}.bak.$(date +%Y%m%d%H%M%S)"
        ln -sf "$src" "$dst"
    else
        ln -s "$src" "$dst"
    fi
}

echo "==> 链接配置文件..."
link_file "$DEVENV_DIR/mise/config.toml" "$HOME/.config/mise/config.toml"
link_file "$DEVENV_DIR/starship/starship.toml" "$HOME/.config/starship.toml"

# 挂载 Git 公共配置（保留本地 user.name / user.email）
if ! git config --global --get-all include.path 2>/dev/null | grep -qxF "$DEVENV_DIR/git/config"; then
    git config --global --add include.path "$DEVENV_DIR/git/config"
fi

echo "==> 安装/更新 mise 工具链..."
"$MISE_BIN" trust "$DEVENV_DIR/mise/config.toml" >/dev/null 2>&1 || true
"$MISE_BIN" trust "$HOME/.config/mise/config.toml" >/dev/null 2>&1 || true
if [[ "$MODE" == "update" ]]; then
    "$MISE_BIN" upgrade -y
else
    "$MISE_BIN" install -y
fi

echo "==> 安装/更新 ZSH 插件..."
ZSH_PLUGIN_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins"
mkdir -p "$ZSH_PLUGIN_DIR"

sync_plugin() {
    local repo="$1"
    local name="$2"
    local dest="$ZSH_PLUGIN_DIR/$name"
    if [[ -d "$dest/.git" ]]; then
        if [[ "$MODE" == "update" ]]; then
            echo "  [update] $name"
            git -C "$dest" pull --ff-only --quiet || true
        else
            echo "  [ok] $name（已存在）"
        fi
    else
        echo "  [clone] $name"
        git clone --depth=1 "https://github.com/$repo.git" "$dest"
    fi
}

sync_plugin "zsh-users/zsh-completions" "zsh-completions"
sync_plugin "zsh-users/zsh-autosuggestions" "zsh-autosuggestions"
sync_plugin "zsh-users/zsh-syntax-highlighting" "zsh-syntax-highlighting"

echo "==> 生成 CLI 自动补全..."
bash "$DEVENV_DIR/zsh/gen-completions.sh"

echo "==> 配置 ~/.zshrc..."
ZSHRC="$HOME/.zshrc"
INIT_LINE='source "$HOME/.devenv/zsh/init.zsh"'
if [[ ! -f "$ZSHRC" ]] || ! grep -qF '.devenv/zsh/init.zsh' "$ZSHRC"; then
    if [[ -f "$ZSHRC" ]]; then
        cp "$ZSHRC" "${ZSHRC}.bak.$(date +%Y%m%d%H%M%S)"
    fi
    printf '# 由 ~/.devenv/install.sh 管理\n%s\n' "$INIT_LINE" > "$ZSHRC"
    echo "  已更新 $ZSHRC"
else
    echo "  $ZSHRC 已配置"
fi

echo ""
echo "初始化完成！请执行以下命令使当前终端生效："
echo "  exec zsh"
if [[ "${SHELL:-}" != *"zsh" ]]; then
    echo ""
    echo "提示：当前默认 Shell 为 ${SHELL:-unknown}，在 Linux 上可执行以下命令切换为 zsh："
    echo "  chsh -s \"$(command -v zsh)\""
fi
