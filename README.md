<img src="assets/icon.svg" width="64" height="64" alt="">

# Winc 功能补丁集（自动云端构建与更新）

基于 [DEEIX-AI/winc](https://github.com/DEEIX-AI/winc) 编写的源码补丁与 GitHub Actions 自动构建仓库。

> **说明**：Winc 是纯 Rust 原生编译的桌面编辑器，目前官方没有提供动态插件/扩展加载机制，因此通过标准 Git 源码补丁（`.patch`）配合 GitHub Actions 自动跟进上游 Release 编译与发布。

## 包含的功能补丁

### 1. 当前行追溯改为 `Ctrl + 左键` 跳转 Git 日志
- 补丁：[patches/0001-inline-blame-require-ctrl-click.patch](patches/0001-inline-blame-require-ctrl-click.patch)
- 鼠标悬停在行尾当前行追溯时仍显示完整提交说明提示，但未按修饰键时保持文本光标，直接左键点击按普通编辑区定位光标/选区处理，不再误跳 Git 日志。
- 按住 `Ctrl`（macOS 为 `⌘`）悬停时即时切换为手型光标，左键点击即可跳转到 Git 日志并选中该提交。

### 2. 顶部文件标签页多行显示
- 补丁：[patches/0002-multiline-tab-bar.patch](patches/0002-multiline-tab-bar.patch)
- 打开多个文件时，顶部标签栏按可用宽度自动换行显示，不再依赖横向滚动隐藏标签。
- 顶栏高度随行数自动扩展并顺推下方编辑区与浮层，右侧工具按钮和窗口控制按钮保持对齐在第一行。
- 最多显示 6 行（且不超过编辑区高度的 40%），超出上限时在最后一行右端自动出现「⌄」按钮列出全部标签；分屏模式下自动保持原有单行排布避免遮挡。

## 使用方法

### 方式一：GitHub Actions 自动跟进上游 Release（推荐，本机无需源码和 Rust）

仓库已内置工作流 [.github/workflows/build-patched-winc.yml](.github/workflows/build-patched-winc.yml)：

1. 将本仓库推送到你自己的 GitHub 仓库，并在仓库的 **Actions** 中启用工作流。
2. 工作流会**每天定时检查** `DEEIX-AI/winc` 的最新 Release：
   - 发现上游发布新版本时，自动拉取该 tag 源码 → 应用补丁 → 云端编译 Windows `x64` 版本 → 自动发布到你仓库的 **Releases**。
   - 若本仓库已存在同名 Release，则自动跳过，不消耗构建额度。
   - 若上游某次改版导致补丁冲突，工作流会报错并通过 GitHub 通知你更新补丁。
3. 你也可以在 **Actions → Auto Build Patched Winc → Run workflow** 手动触发，指定任意上游 tag 或强制重编。
4. 从你仓库的 **Releases** 下载：
   - `Winc-<version>-windows-x64-setup.exe`（推荐）：NSIS 安装包，安装后 Winc 应用内自动更新会直接从本仓库检测并一键升级到带补丁的新版本；
   - `Winc-<version>-windows-x64-patched-portable.zip`：便携版压缩包，解压即用；
   - `winc.exe`：单文件主程序。

### 方式二：使用脚本本地应用/编译

Windows (PowerShell)：

```powershell
# 自动克隆 Winc 到 .\winc-upstream 并应用补丁
.\apply-patch.ps1

# 应用到你本地已有的 Winc 源码目录
.\apply-patch.ps1 -WincDir D:\path\to\winc

# 应用补丁并直接编译 release 版本（需已安装 Rust）
.\apply-patch.ps1 -WincDir D:\path\to\winc -Build

# 回滚补丁
.\apply-patch.ps1 -WincDir D:\path\to\winc -Revert
```

macOS / Linux (Bash)：

```bash
chmod +x ./apply-patch.sh
./apply-patch.sh /path/to/winc --build
```

### 方式三：手动 `git apply`

```bash
cd /path/to/winc
git apply /path/to/patches/0001-inline-blame-require-ctrl-click.patch
cargo build --release
```

运行相关测试验证（需 Rust 工具链）：

```bash
cargo test -p winc-app inline_blame_hover_shows_full_commit_and_click_opens_log
```
