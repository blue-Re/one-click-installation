# 一键装机脚本（macOS + Windows）

换新电脑时，跑一条命令把开发环境装回来。清单化维护，下次再换机只改清单。

- **macOS** → 用本目录下的 `install.sh`（Homebrew + Bash），见下文。
- **Windows** → 用 [`windows/`](windows/) 目录下的 `install.ps1`（winget + PowerShell），见 [windows/README.md](windows/README.md)。

Windows 默认配置 Oh My Posh；要使用与 Mac 相同的 Oh My Zsh，可在 `windows\` 下运行 `.\install.ps1 -Select 35`，通过 WSL2 安装（见 [Windows 说明](windows/README.md#windows-上使用-oh-my-zsh)）。

VS Code 插件清单 [`config/vscode-extensions.txt`](config/vscode-extensions.txt) **两个平台共用同一份**，只维护一处。

---

# macOS 版

换新 Mac 时，跑一条命令把开发环境装回来。

## 快速开始

```bash
cd one-click-installation
chmod +x install.sh scripts/*.sh
./install.sh
```

跑完后执行 `source ~/.zshrc` 或重开终端。

> 首次会先弹「Xcode 命令行工具」安装框，点安装等它装完；Homebrew 安装脚本也会交互式询问，跟着提示走即可。

## 它装了什么

| 步骤 | 内容 |
|------|------|
| `00-preflight` | 检查 macOS、安装 Xcode 命令行工具 |
| `10-homebrew` | 用 gitee 镜像装 Homebrew，并切换到国内下载源加速 |
| `20-brew-bundle` | 按 [`Brewfile`](Brewfile) 装：git/mysql/postgresql/mongodb、Chrome、VS Code、Docker Desktop、Tailscale |
| `30-oh-my-zsh` | oh-my-zsh + autosuggestions + syntax-highlighting，配好 `plugins` 数组 |
| `40-nvm-node` | nvm + Node LTS，写好环境变量 |
| `45-java` | OpenJDK 21（含 javac），配置 `JAVA_HOME` / `PATH` 并校验版本 |
| `46-python` | Python 3.12（含 pip / venv），配置 `python` / `python3` / `pip` / `pip3` 命令路径 |
| `50-node-packages` | corepack 启用 pnpm / yarn，npm 切国内源 |
| `60-vscode-extensions` | 按 [`config/vscode-extensions.txt`](config/vscode-extensions.txt) 装 VS Code 插件 |
| `70-databases` | 启动三个数据库，root 密码统一设为 `12345678` |
| `90-manual-notes` | 打印需手动完成的部分（Chrome 扩展、完整版 Xcode、Tailscale 登录） |

## 常用操作

只跑某几步（按前缀数字）：
```bash
./install.sh 40 50        # 只装 node 和 pnpm/yarn
./install.sh 45 46        # 只装 Java 和 Python（需先有 Homebrew）
```

跳过某步：
```bash
SKIP="70" ./install.sh    # 不碰数据库
```

单独重跑一步：
```bash
bash scripts/60-vscode-extensions.sh
```

## 怎么维护清单

- **加/减软件**：编辑 [`Brewfile`](Brewfile)，一行一个。`brew` 是 CLI，`cask` 是 GUI 应用。
- **Java / Python 版本**：分别在 [`scripts/45-java.sh`](scripts/45-java.sh)、[`scripts/46-python.sh`](scripts/46-python.sh) 维护；不在 Brewfile 里重复安装。跳过这两个环境可用 `SKIP="45 46" ./install.sh`。
- **加/减 VS Code 插件**：编辑 [`config/vscode-extensions.txt`](config/vscode-extensions.txt)，一行一个扩展 ID。
- **从现有机器导出清单**（换机前在老电脑上跑）：
  ```bash
  brew bundle dump --file=Brewfile.mine --describe --force   # 导出 brew 清单
  code --list-extensions > config/vscode-extensions.mine.txt  # 导出 VS Code 插件
  ```

## 说明与注意

- **脚本可重复运行**：已装的会跳过，改完清单重跑只补新增的。
- **Java / Python**：默认 JDK 21、Python 3.12，装完执行 `source ~/.zshrc` 或重开终端。可用 `java --version`、`javac --version`、`python3 --version`、`python3 -m pip --version` 检查；项目依赖建议使用 `python3 -m venv .venv` 创建虚拟环境后安装，避免修改 Homebrew 管理的全局 Python。
- **数据库**：MySQL / PostgreSQL(root 超级用户) / MongoDB 的 root 密码都设为 `12345678`。MongoDB 默认不强制鉴权，如需强制登录见脚本末尾提示。数据库初始化受环境影响较大，若失败脚本会打印手动命令而不中断。
- **Chrome 扩展**：无法命令行批量装，跑到最后会打印 6 个扩展的安装链接，手动点一下。
- **Tailscale**：装的是官网 Standalone 版（`cask "tailscale-app"`），登录要手动点菜单栏图标。别同时装 App Store 版，两者冲突会让网络扩展起不来。
- **完整版 Xcode**：体积大且要登录 Apple ID，默认不装（`Brewfile` 里已注释）。日常前端用命令行工具就够。
- **国内网络**：已尽量用 gitee / 中科大 / npmmirror 镜像。nvm、oh-my-zsh 个别源若仍慢，脚本里有 fallback 或可自行替换镜像地址。
