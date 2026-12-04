param(
    [Parameter(Position = 0)]
    [string]$WincDir = ".\winc-upstream",

    [string]$Branch = "dev",

    [switch]$Build,

    [switch]$Revert
)

$ErrorActionPreference = "Stop"
$PatchFiles = Get-ChildItem -Path (Join-Path $PSScriptRoot "patches") -Filter "*.patch" | Sort-Object Name

if (-not $PatchFiles -or $PatchFiles.Count -eq 0) {
    throw "未找到任何补丁文件"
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
    $reversed = $PatchFiles | Sort-Object Name -Descending
    foreach ($patch in $reversed) {
        Write-Host "正在回滚补丁: $($patch.Name) ..."
        git -C $WincDir apply --reverse --check $patch.FullName
        if ($LASTEXITCODE -ne 0) { throw "补丁回滚检查失败: $($patch.Name)" }
        git -C $WincDir apply --reverse $patch.FullName
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }
    Write-Host "全部补丁已回滚。"
    exit 0
}

foreach ($patch in $PatchFiles) {
    Write-Host "正在应用补丁: $($patch.Name) ..."
    git -C $WincDir apply --check $patch.FullName
    if ($LASTEXITCODE -ne 0) {
        throw "补丁检查失败 ($($patch.Name))：目标仓库可能已应用该补丁，或上游代码已发生冲突。"
    }
    git -C $WincDir apply $patch.FullName
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
Write-Host "全部补丁应用成功！"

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
