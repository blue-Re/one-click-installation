# Windows 一键装机脚本

macOS 版的 Windows 对等实现。工具换成 Windows 生态，但覆盖内容一致。

## 快速开始

1. 按 `Win`，输入 **PowerShell** 或 **Windows Terminal**，右键 **以管理员身份运行**。
2. `cd` 到本目录（`windows\`），执行：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

跑完后**关闭并重开终端**让配置生效。

> 说明：`-ExecutionPolicy Bypass` 是为了让脚本能运行（Windows 默认禁止运行未签名脚本），只对这一次执行生效，不改系统全局策略。

## macOS ↔ Windows 对应关系

| 需求 | macOS 版用 | Windows 版用 |
|------|-----------|-------------|
| 包管理器 | Homebrew | **winget**（系统自带） |
| 脚本语言 | Bash | **PowerShell** |
| Shell 美化/插件 | oh-my-zsh + 插件 | PowerShell 默认用 **Oh My Posh + PSReadLine + posh-git + Terminal-Icons**；WSL2 可选 **Oh My Zsh** |
| Node 版本管理 | nvm | **nvm-windows** |
| Java | **OpenJDK 21**（Homebrew） | **Temurin JDK 21**（winget），均配置 `JAVA_HOME` |
| Python | **Python 3.12**（Homebrew） | **Python 3.12**（winget），均包含 pip / venv |
| pnpm / yarn | corepack | corepack（相同） |
| VS Code 插件 | 同一份清单 | **复用同一份**（`..\config\vscode-extensions.txt`） |
| Xcode | 命令行工具 | 无（Windows 没有，已跳过） |
| 数据库 | brew | winget + 安装参数 |

## 步骤一览

| 步骤 | 内容 |
|------|------|
| `00-preflight` | 检查系统/PowerShell，提示管理员权限 |
| `10-winget` | 确认 winget 可用 |
| `20-packages` | 按 [`packages.winget`](packages.winget) 装：Git、PowerShell7、Windows Terminal、Oh My Posh、nvm、VS Code、Chrome、Docker Desktop、mongosh、Tailscale |
| `30-powershell` | 配置 Oh My Posh + PSReadLine（历史自动建议/语法高亮）+ posh-git + 图标，写入 profile |
| `35-wsl-zsh`（可选） | WSL2 Ubuntu + Zsh + Oh My Zsh，包含自动建议、语法高亮及 git/node/npm/docker/vscode 插件 |
| `40-node` | nvm-windows 装 Node LTS（配国内镜像） |
| `45-java` | winget 装 Temurin JDK 21（含 javac），设置当前用户的 `JAVA_HOME` / `PATH` 并校验版本 |
| `46-python` | winget 装 Python 3.12（含 pip / venv），设置解释器和 Scripts 的命令路径并校验版本 |
| `50-node-packages` | corepack 启用 pnpm/yarn，npm 切国内源 |
| `60-vscode-extensions` | 复用根目录 `config/vscode-extensions.txt` 装插件 |
| `70-databases` | 装 PostgreSQL/MongoDB/MySQL，密码统一 `12345678` |
| `90-manual-notes` | 打印需手动完成的部分 |

## 常用操作

```powershell
.\install.ps1 40 50          # 只装 Node 和 pnpm/yarn
.\install.ps1 -Select 45,46  # 只装 Java 和 Python（需先有 winget）
.\install.ps1 -Select 35     # 只装 WSL Ubuntu + Oh My Zsh
.\install.ps1 -WithWslZsh   # 全部步骤，包含可选的 WSL Oh My Zsh
.\install.ps1 -Skip 70       # 跳过数据库
.\install.ps1 -Skip 45,46   # 跳过 Java 和 Python
.\scripts\60-vscode-extensions.ps1   # 单独重跑某步
```

## Windows 上使用 Oh My Zsh

Oh My Zsh 官方支持 Windows 的 **WSL2** 环境，需要先有 Zsh。原生 PowerShell 使用上面的 Oh My Posh 配置；`JanDeDobbeleer.OhMyPosh` 已在软件清单中。

真正的 Oh My Zsh 通过第 `35` 步安装，默认整套安装不启用；可加 `-WithWslZsh` 或单独选 `35`。

首次会运行 `wsl --install --distribution Ubuntu --no-launch`。按系统提示重启后，从开始菜单打开 Ubuntu 并创建 Linux 用户和密码，再重跑 `35`。初始化未完成时该步会明确报未完成。随后安装 Zsh / Oh My Zsh，保留并备份已有 `.zshrc`，并把该 Linux 用户的默认 Shell 设为 Zsh；需要提权时会询问 **Linux 用户密码**。

已有 WSL2 Ubuntu / Debian 时，可指定发行版及用户：

```powershell
.\scripts\35-wsl-zsh.ps1 -Distribution Ubuntu-24.04 -LinuxUser yourname
wsl --distribution Ubuntu-24.04    # 打开已配置的 Zsh
```

安装脚本需要访问 GitHub 和发行版的软件源。WSL 有自己的 Linux 环境；本仓库其余 Windows 步骤中的 Node / Java / Python 安装在 Windows 侧。

## 重要说明

- **可重复运行**：winget/插件/模块都会跳过已装项，改完清单重跑只补新增。
- **Java / Python**：版本与安装逻辑分别在 [`scripts/45-java.ps1`](scripts/45-java.ps1)、[`scripts/46-python.ps1`](scripts/46-python.ps1) 维护，不在通用软件清单里重复安装。装完重开终端，用 `java --version`、`javac --version`、`python --version`、`python -m pip --version` 检查。Java 设置当前用户的 `JAVA_HOME`，Python 路径包含解释器目录和 Scripts；若机器上另有旧环境抢占命令，检查 PATH 顺序。
- **Python 虚拟环境**：在项目目录运行 `python -m venv .venv`，再执行 `.\.venv\Scripts\Activate.ps1` 后安装项目依赖。
- **PATH 刷新**：装完 nvm 等工具，同一个终端里命令有时还认不到，需**重开终端**。若第 40 步提示找不到 `nvm`，重开管理员终端后单独跑 `.\scripts\40-node.ps1` 即可。
- **数据库**：
  - **PostgreSQL**：安装时直接把超级用户 `postgres` 密码设为 `12345678`，并额外建一个 `root` 超级用户（与 mac 一致）。
  - **MongoDB**：装成 Windows 服务，建 `root` 用户（密码 `12345678`）；默认不强制鉴权，需要的话按脚本提示改 `mongod.cfg`。
  - **MySQL**：winget 装的是 *MySQL Installer*（不是服务端本体），多数情况下需要再用它的向导装 Server 并把 root 密码设为 `12345678`——脚本会检测并给出提示。
- **Chrome 扩展**：无法命令行装，最后会打印 6 个安装链接。
- **Tailscale**：装完从开始菜单打开登录即可（登录无法脚本化）；`winget` 装的是官网版本，别再用 Microsoft Store 里的同名 App。
- **字体**：想让提示符图标好看，装 Nerd Font：`oh-my-posh font install CascadiaCode`，再在 Windows Terminal 设置里选该字体。
- **网络**：nvm、npm 已配国内镜像；winget 本体走微软/厂商源，一般可直连。

## 从现有 Windows 机器导出清单（换机前）

```powershell
winget export -o packages.json                       # 导出已装 winget 软件
code --list-extensions > ..\config\vscode-extensions.mine.txt  # 导出 VS Code 插件
```
