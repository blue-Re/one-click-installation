#!/usr/bin/env bash
# 由 35-wsl-zsh.ps1 在 WSL 的普通 Linux 用户下执行。
set -euo pipefail

if [ "$(uname -s)" != Linux ] || ! command -v apt-get >/dev/null 2>&1; then
  echo '此步骤需要 WSL Ubuntu / Debian（apt-get）。' >&2
  exit 1
fi
if [ "$(id -u)" -eq 0 ]; then
  echo '请以普通 Linux 用户运行，不要用 root 或 sudo 执行整个脚本。' >&2
  exit 1
fi

if ! command -v zsh >/dev/null 2>&1 || ! command -v git >/dev/null 2>&1 \
  || ! command -v curl >/dev/null 2>&1 || [ ! -s /etc/ssl/certs/ca-certificates.crt ]; then
  sudo apt-get update
  sudo apt-get install -y zsh git curl ca-certificates
fi

# 手动安装框架，只添加我们自己的配置块，不替换用户已有的 .zshrc。
umask 022
omz_dir="$HOME/.oh-my-zsh"
if [ ! -s "$omz_dir/oh-my-zsh.sh" ]; then
  git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$omz_dir"
fi

for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  plugin_dir="$omz_dir/custom/plugins/$plugin"
  if [ ! -s "$plugin_dir/$plugin.plugin.zsh" ]; then
    git clone --depth=1 "https://github.com/zsh-users/$plugin.git" "$plugin_dir"
  fi
done

# .zshenv 可能定义自己的配置目录；与启动 Zsh 时使用同一处。
zsh_config_dir="$(zsh -c 'print -r -- "${ZDOTDIR:-$HOME}"')"
zshrc="$zsh_config_dir/.zshrc"
mkdir -p "$(dirname "$zshrc")"
touch "$zshrc"
if ! grep -qF '# >>> oci-wsl-zsh >>>' "$zshrc"; then
  if [ -s "$zshrc" ]; then
    cp -p "$zshrc" "$zshrc.oci-backup-$(date +%Y%m%d%H%M%S)"
  fi
  cat >> "$zshrc" <<'ZSHRC'

# >>> oci-wsl-zsh >>>
# 已有 Oh My Zsh 配置时复用现有主题和插件。
if (( ! ${+functions[omz]} )); then
  export ZSH="$HOME/.oh-my-zsh"
  ZSH_THEME="${ZSH_THEME:-robbyrussell}"
  plugins=(git node npm docker vscode)
  source "$ZSH/oh-my-zsh.sh"
fi
for _oci_plugin in git node npm docker vscode; do
  if (( ! ${plugins[(Ie)$_oci_plugin]} )); then
    omz plugin load "$_oci_plugin"
    plugins+=("$_oci_plugin")
  fi
done
# 语法高亮放最后加载。外部插件使用本步骤安装的路径。
for _oci_plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  if (( ! ${plugins[(Ie)$_oci_plugin]} )); then
    source "$HOME/.oh-my-zsh/custom/plugins/$_oci_plugin/$_oci_plugin.plugin.zsh"
    plugins+=("$_oci_plugin")
  fi
done
unset _oci_plugin
# <<< oci-wsl-zsh <<<
ZSHRC
fi

zsh -n "$zshrc"
DISABLE_AUTO_UPDATE=true zsh -i -c '(( ${+functions[omz]} && ${+functions[_zsh_autosuggest_start]} && ${+functions[_zsh_highlight]} ))'
zsh_bin="$(command -v zsh)"
linux_user="$(id -un)"
if [ "$(getent passwd "$linux_user" | cut -d: -f7)" != "$zsh_bin" ]; then
  sudo chsh -s "$zsh_bin" "$linux_user"
fi
zsh --version
echo 'Oh My Zsh 已就绪；重新打开该 WSL 发行版即可使用。'
