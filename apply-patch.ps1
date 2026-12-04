param(
    [Parameter(Position = 0)]
    [string]$WincDir = ".\winc-upstream",

    [string]$Branch = "dev",

    [switch]$Build,

    [switch]$Revert
)

$ErrorActionPreference = "Stop"
$PatchFile = Join-Path $PSScriptRoot "patches\0001-inline-blame-require-ctrl-click.patch"

if (-not (Test-Path $PatchFile)) {
    throw "未找到补丁文件: $PatchFile"
}

if (-not (Test-Path $WincDir)) {
    if ($Revert) {
        throw "目录不存在，无法回滚: $WincDir"
    }
    Write-Host "正在克隆 DEEIX-AI/winc ($Branch) 到 $WincDir ..."
    git clone -c core.longpaths=true --depth 1 --branch $Branch https://github.com/DEEIX-AI/winc.git $WincDir
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if ($Revert) {
    Write-Host "正在回滚补丁..."
    git -C $WincDir apply --reverse --check $PatchFile
    if ($LASTEXITCODE -ne 0) { throw "补丁回滚检查失败（可能尚未应用或代码已改动）。" }
    git -C $WincDir apply --reverse $PatchFile
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Write-Host "补丁已回滚。"
    exit 0
}

Write-Host "正在检查补丁兼容性..."
git -C $WincDir apply --check $PatchFile
if ($LASTEXITCODE -ne 0) {
    throw "补丁检查失败：目标仓库可能已应用该补丁，或上游代码已发生冲突。"
}

Write-Host "正在应用补丁..."
git -C $WincDir apply $PatchFile
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host "补丁应用成功！"

if ($Build) {
    Write-Host "正在构建 Winc (release)..."
    Push-Location $WincDir
    try {
        cargo build --release
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    } finally {
        Pop-Location
    }
    Write-Host "构建完成：$WincDir\target\release\winc.exe"
}
