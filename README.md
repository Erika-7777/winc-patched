<img src="assets/icon.svg" width="64" height="64" alt="">

# Winc 补丁：当前行追溯改为 Ctrl+左键跳转 Git 日志

基于 [DEEIX-AI/winc](https://github.com/DEEIX-AI/winc) 编写的源码补丁。

> **说明**：Winc 是纯 Rust 原生编译的桌面编辑器，目前官方没有提供动态插件/扩展加载机制，因此该功能以标准 Git 源码补丁（`.patch`）的形式提供，应用后重新编译即可生效。

## 行为变更

| 操作 | 修改前 | 修改后 |
| --- | --- | --- |
| 鼠标悬停在行尾当前行追溯 | 显示完整提交说明提示，光标为手型 | 仍显示完整提交说明提示，未按修饰键时保持文本光标 |
| 普通左键点击行尾当前行追溯 | 直接跳转到 Git 日志 | 按普通编辑区点击处理（定位光标/拖选文本），不再误跳转 |
| 按住 `Ctrl`（macOS 为 `⌘`）悬停 | 手型光标 | 立即切换为手型光标 |
| 按住 `Ctrl`（macOS 为 `⌘`）+ 左键点击 | 跳转到 Git 日志 | 跳转到 Git 日志并定位到该提交 |

> 左侧独立的「逐行追溯」栏（`Target::Blame`）行为保持不变，仍可直接单击跳转。

## 补丁文件

- [patches/0001-inline-blame-require-ctrl-click.patch](patches/0001-inline-blame-require-ctrl-click.patch)

已验证在 `DEEIX-AI/winc` 的 `dev` 和 `main` 分支上均可零冲突应用，涉及文件：

1. `crates/winc-app/src/app/input/mouse/click.rs`：`Target::InlineBlame` 仅在 `self.link_modifier()` 按下时调用 `self.click_blame(line)`，否则回退到 `self.click_editor(x, y)`。
2. `crates/winc-app/src/app/input/mouse/target.rs`：悬停在 `Hover::InlineBlame` 上仅在按下修饰键时显示 `CursorIcon::Pointer`，未按修饰键时纳入 `in_text` 显示 `CursorIcon::Text`。
3. `crates/winc-app/src/app/lifecycle/events.rs`：`WindowEvent::ModifiersChanged` 在鼠标悬停于 `Hover::InlineBlame` 时即时刷新光标图标。
4. `crates/winc-app/src/app/snapshot/git/blame.rs`：更新 `inline_blame_hover_shows_full_commit_and_click_opens_log` 单元测试，覆盖无修饰键点击与修饰键点击两种路径。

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
