# 46 Python：安装 Python 3.12（含 pip / venv），配置命令路径。
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"

Write-Step '安装 Python 3.12'
Install-WingetPackage -Id 'Python.Python.3.12' -Scope 'user'
Update-SessionPath

# 直接定位解释器，避免命中 WindowsApps 的 Microsoft Store 占位命令。
$candidates = @(
  foreach ($key in @(
    'HKCU:\Software\Python\PythonCore\3.12*\InstallPath',
    'HKLM:\Software\Python\PythonCore\3.12*\InstallPath',
    'HKLM:\Software\WOW6432Node\Python\PythonCore\3.12*\InstallPath'
  )) {
    (Get-ItemProperty -Path $key -ErrorAction SilentlyContinue).ExecutablePath
  }
  if ($env:LOCALAPPDATA) {
    Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Programs\Python\Python312*\python.exe') -ErrorAction SilentlyContinue |
      Select-Object -ExpandProperty FullName
  }
  foreach ($root in (@($env:ProgramW6432, $env:ProgramFiles, ${env:ProgramFiles(x86)}) | Where-Object { $_ } | Select-Object -Unique)) {
    Get-ChildItem (Join-Path $root 'Python312*\python.exe') -ErrorAction SilentlyContinue |
      Select-Object -ExpandProperty FullName
  }
)
$pythonBin = $null
foreach ($candidate in $candidates) {
  if ($candidate -and (Test-Path $candidate)) {
    & $candidate -c 'import sys, venv; sys.exit(0 if sys.version_info[:2] == (3, 12) else 1)'
    if ($LASTEXITCODE -eq 0) { $pythonBin = $candidate; break }
  }
}
if (-not $pythonBin) { throw '未找到 Python 3.12，请检查安装结果后重跑第 46 步。' }

$pythonVersion = & $pythonBin --version
if ($LASTEXITCODE -ne 0) { throw 'Python 版本校验失败。' }
$pipVersion = & $pythonBin -m pip --version
if ($LASTEXITCODE -ne 0) { throw 'pip 校验失败，请修复 Python 安装并勾选 pip 后重跑第 46 步。' }

$pythonDir = Split-Path -Parent $pythonBin
Add-UserPath -Directories @($pythonDir, (Join-Path $pythonDir 'Scripts'))
Write-Ok "$pythonVersion / $pipVersion"
Write-Log '项目依赖建议放进虚拟环境：python -m venv .venv; .\.venv\Scripts\Activate.ps1'
