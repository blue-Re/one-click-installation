#!/usr/bin/env bash
# 45 Java：安装 JDK 21，配置 JAVA_HOME / PATH，并验证开发工具。
set -euo pipefail
source "$(dirname "$0")/lib.sh"

step "安装 Java（OpenJDK 21）"
load_homebrew

if brew list --versions openjdk@21 >/dev/null 2>&1; then
  ok "openjdk@21 已安装"
else
  brew install openjdk@21
fi

export JAVA_HOME="$(brew --prefix openjdk@21)/libexec/openjdk.jdk/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"
if [ ! -x "$JAVA_HOME/bin/java" ] || [ ! -x "$JAVA_HOME/bin/javac" ]; then
  err "未找到完整 JDK，请检查：$JAVA_HOME"
  exit 1
fi

JAVA_VERSION="$(java --version)"
JAVAC_VERSION="$(javac --version)"
if [[ "$JAVA_VERSION" != "openjdk 21"* ]] || [[ "$JAVAC_VERSION" != "javac 21"* ]]; then
  err "JDK 版本校验失败：$JAVA_VERSION / $JAVAC_VERSION"
  exit 1
fi

# 直接配置公式中的 JDK，不依赖系统 Java 包装命令，也无需 sudo 建链接。
append_block "$HOME/.zshrc" "java21" \
  "export JAVA_HOME=\"$JAVA_HOME\"
export PATH=\"\$JAVA_HOME/bin:\$PATH\""

ok "${JAVA_VERSION%%$'\n'*} / $JAVAC_VERSION"
log "JAVA_HOME=$JAVA_HOME"
