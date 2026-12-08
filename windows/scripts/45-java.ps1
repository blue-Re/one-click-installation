# 45 Java：安装 Temurin JDK 21，配置 JAVA_HOME / PATH。
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"

Write-Step '安装 Java（Temurin JDK 21）'
Install-WingetPackage -Id 'EclipseAdoptium.Temurin.21.JDK'
Update-SessionPath

# 优先找刚安装的 Temurin；也兼容已有的自定义 JAVA_HOME。
$candidates = @(
  foreach ($root in (@($env:ProgramW6432, $env:ProgramFiles) | Where-Object { $_ } | Select-Object -Unique)) {
    Get-ChildItem (Join-Path $root 'Eclipse Adoptium\jdk-21*') -Directory -ErrorAction SilentlyContinue |
      Sort-Object LastWriteTime -Descending | Select-Object -ExpandProperty FullName
  }
  [Environment]::GetEnvironmentVariable('JAVA_HOME', 'User')
  [Environment]::GetEnvironmentVariable('JAVA_HOME', 'Machine')
  $env:JAVA_HOME
)
$javaHome = $null
foreach ($candidate in $candidates) {
  if (-not $candidate) { continue }
  $releaseFile = Join-Path $candidate 'release'
  if ((Test-Path (Join-Path $candidate 'bin\java.exe')) -and
      (Test-Path (Join-Path $candidate 'bin\javac.exe')) -and
      (Test-Path $releaseFile) -and
      ((Get-Content -Raw $releaseFile) -match '(?m)^JAVA_VERSION="21(?:\.|["+])')) {
    $javaHome = $candidate
    break
  }
}
if (-not $javaHome) { throw '未找到 JDK 21，请检查 Temurin 安装结果后重跑第 45 步。' }

$javaVersion = & (Join-Path $javaHome 'bin\java.exe') --version
if ($LASTEXITCODE -ne 0) { throw 'java --version 校验失败。' }
$javacVersion = & (Join-Path $javaHome 'bin\javac.exe') --version
if ($LASTEXITCODE -ne 0) { throw 'javac --version 校验失败。' }

[Environment]::SetEnvironmentVariable('JAVA_HOME', $javaHome, 'User')
$env:JAVA_HOME = $javaHome
Add-UserPath -Directories @((Join-Path $javaHome 'bin'))
Write-Ok "$(@($javaVersion)[0]) / $javacVersion"
Write-Log "JAVA_HOME=$javaHome"
