#!/usr/bin/env bash
# 46 Python：安装 Python 3.12（含 pip / venv），配置命令路径。
set -euo pipefail
source "$(dirname "$0")/lib.sh"

step "安装 Python 3.12"
load_homebrew

if brew list --versions python@3.12 >/dev/null 2>&1; then
  ok "python@3.12 已安装"
else
  brew install python@3.12
fi

PYTHON_PREFIX="$(brew --prefix python@3.12)"
PYTHON_BIN="$PYTHON_PREFIX/bin/python3.12"
# libexec/bin 提供 python / python3 / pip / pip3，避免命中系统 Python。
export PATH="$PYTHON_PREFIX/libexec/bin:$PYTHON_PREFIX/bin:$PATH"
if [ ! -x "$PYTHON_BIN" ]; then
  err "未找到 Python：$PYTHON_BIN"
  exit 1
fi

"$PYTHON_BIN" -c 'import sys, venv; sys.exit(0 if sys.version_info[:2] == (3, 12) else 1)'
PYTHON_VERSION="$("$PYTHON_BIN" --version)"
PIP_VERSION="$("$PYTHON_BIN" -m pip --version)"

append_block "$HOME/.zshrc" "python312-path" \
  "export PATH=\"$PYTHON_PREFIX/libexec/bin:$PYTHON_PREFIX/bin:\$PATH\""

ok "$PYTHON_VERSION / $PIP_VERSION"
log "项目依赖建议放进虚拟环境：python3 -m venv .venv && source .venv/bin/activate"
