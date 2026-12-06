# devenv

跨平台（macOS / Linux）极简开发环境初始化配置，基于 `mise` 管理运行时与现代 CLI，不依赖 Homebrew 或 root 权限。

## 快速初始化

在新机器上一行命令克隆并完成初始化：

```bash
git clone https://github.com/maguowei/.devenv.git ~/.devenv && ~/.devenv/install.sh && exec zsh
```

若仓库已存在于 `~/.devenv`，可直接执行：

```bash
~/.devenv/install.sh && exec zsh
```

升级工具、插件并重建补全脚本：

```bash
~/.devenv/install.sh --update
```

## 包含内容

- **mise 工具链**（`mise/config.toml`）：`go`、`node`、`python`、`uv`、`pnpm`、`starship`、`fzf`、`zoxide`、`atuin`、`direnv`、`eza`、`bat`、`fd`、`ripgrep`、`delta`、`jq`、`gh`、`claude-code`、`antigravity-cli`、`pi`
- **ZSH 插件**：`zsh-completions`、`zsh-autosuggestions`、`zsh-syntax-highlighting`
- **自动补全**：通过 `zsh/gen-completions.sh` 为 `mise`、`uv`、`gh`、`pnpm`、`starship`、`atuin`、`rg`、`fd`、`bat`、`delta` 生成补全脚本到 `~/.local/share/zsh/site-functions/`
- **Git 公共配置**（`git/config`）：`delta` 分页、Dracula 主题、`pull.ff = only`、`init.defaultBranch = main`

## 注意事项

- **AI CLI 跳过权限确认别名**（`zsh/init.zsh`）：为提升个人使用效率，配置中默认覆盖了以下 AI CLI 命令以允许跳过权限确认（同时提供了 `ccc`、`ccr`、`ccf`、`ccw`、`ccp` 等快捷别名）：
  - `claude` → `claude --allow-dangerously-skip-permissions`
  - `agy` → `agy --dangerously-skip-permissions`
  - **安全提示**：跳过权限确认会允许工具在无人工确认的情况下执行命令或修改文件，请仅在可信项目环境中使用。如需恢复默认行为，可在 `zsh/init.zsh` 中注释或移除对应 `alias`，或临时使用 `command claude` / `command agy`（或 `unalias claude agy`）绕过别名。

## 新机器手动补充

```bash
git config --global user.name "your-name"
git config --global user.email "you@example.com"
```
