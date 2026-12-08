# 35 可选：在 WSL2 的 Ubuntu / Debian 中安装真正的 Oh My Zsh。
[CmdletBinding()]
param(
  [ValidateNotNullOrEmpty()]
  [string]$Distribution = 'Ubuntu',
  [string]$LinuxUser
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"

Write-Step "安装 WSL Oh My Zsh（$Distribution）"
if (-not (Test-Cmd wsl.exe)) {
  throw '未找到 wsl.exe。需要 Windows 10 2004+ 或 Windows 11；请先安装 WSL 后重跑第 35 步。'
}

# Windows PowerShell 5.1 会把原生 stderr 当作错误；探测失败由退出码处理。
function Read-WslOutput {
  param([string[]]$Arguments)
  $ErrorActionPreference = 'Continue'
  $outputLines = @(& wsl.exe @Arguments 2>$null)
  [pscustomobject]@{ Lines = $outputLines; ExitCode = $LASTEXITCODE }
}

# wsl.exe 的列表在 Windows PowerShell 5.1 中可能含 UTF-16 NUL 字符。
$listResult = Read-WslOutput -Arguments @('--list', '--quiet')
$distributions = @($listResult.Lines | ForEach-Object { ($_ -replace "`0", '').Trim() })
if ($listResult.ExitCode -ne 0 -or $distributions -notcontains $Distribution) {
  Write-Log "安装 WSL 和 $Distribution（可能需要管理员权限及重启）..."
  & wsl.exe --install --distribution $Distribution --no-launch
  if ($LASTEXITCODE -notin @(0, 3010)) {
    throw "WSL 安装未成功（退出码 $LASTEXITCODE），请检查上面的系统提示。"
  }
  Write-Warn2 "请按系统提示重启，从开始菜单打开 $Distribution，创建 Linux 用户和密码。"
  throw 'WSL / Linux 用户初始化尚未完成；完成后重新运行 .\install.ps1 -Select 35。'
}

$versionResult = Read-WslOutput -Arguments @('--list', '--verbose')
if ($versionResult.ExitCode -ne 0) { throw '无法读取 WSL 版本，请运行 wsl --status 检查后重试。' }
$versionPattern = '^\s*\*?\s*' + [regex]::Escape($Distribution) + '\s+.+?\s+([12])\s*$'
$wslVersion = $null
foreach ($line in $versionResult.Lines) {
  if (($line -replace "`0", '') -match $versionPattern) { $wslVersion = $Matches[1]; break }
}
if ($wslVersion -ne '2') {
  throw "需要 WSL2。请用 wsl --list --verbose 检查；若为 WSL1，可运行 wsl --set-version $Distribution 2 后重试。"
}

$wslArguments = @('--distribution', $Distribution)
if ($LinuxUser) { $wslArguments += @('--user', $LinuxUser) }
$uidResult = Read-WslOutput -Arguments ($wslArguments + @('--exec', 'id', '-u'))
if ($uidResult.ExitCode -ne 0) {
  throw "无法启动 $Distribution 的 Linux 用户，请先打开该发行版完成初始化后重试。"
}
$linuxUid = (($uidResult.Lines -join '') -replace "`0", '').Trim()
if ($linuxUid -notmatch '^\d+$' -or $linuxUid -eq '0') {
  throw '请先在 WSL 中创建普通 Linux 用户并设为默认用户，或单独运行本步骤并传入 -LinuxUser 用户名。'
}

$scriptFile = Join-Path $PSScriptRoot 'wsl\oh-my-zsh.sh'
$linuxPathOutput = & wsl.exe @wslArguments --exec wslpath -a -u $scriptFile
if ($LASTEXITCODE -ne 0 -or -not $linuxPathOutput) { throw '无法转换脚本路径，请确认 WSL 可访问当前仓库。' }
$linuxScript = (($linuxPathOutput -join '') -replace "`0", '').Trim()

# 直接传文件路径，保留终端输入供 Linux sudo 询问密码。
& wsl.exe @wslArguments --exec bash $linuxScript
if ($LASTEXITCODE -ne 0) { throw "WSL Oh My Zsh 配置失败（退出码 $LASTEXITCODE）。" }
Write-Ok "已为 $Distribution 的 Linux 用户配置 Oh My Zsh、自动建议和语法高亮。"
Write-Log "从 Windows Terminal 打开 $Distribution，或运行：wsl --distribution $Distribution"
