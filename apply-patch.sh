#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_FILE="${SCRIPT_DIR}/patches/0001-inline-blame-require-ctrl-click.patch"

WINC_DIR="${1:-./winc-upstream}"
BRANCH="${WINC_BRANCH:-dev}"
DO_BUILD=0
DO_REVERT=0

for arg in "${@:2}"; do
  case "$arg" in
    --build) DO_BUILD=1 ;;
    --revert) DO_REVERT=1 ;;
    *) echo "未知参数: $arg" >&2; exit 1 ;;
  esac
done

if [[ ! -f "$PATCH_FILE" ]]; then
  echo "未找到补丁文件: $PATCH_FILE" >&2
  exit 1
fi

if [[ ! -d "$WINC_DIR" ]]; then
  if [[ "$DO_REVERT" -eq 1 ]]; then
    echo "目录不存在，无法回滚: $WINC_DIR" >&2
    exit 1
  fi
  echo "正在克隆 DEEIX-AI/winc (${BRANCH}) 到 ${WINC_DIR} ..."
  git clone --depth 1 --branch "$BRANCH" https://github.com/DEEIX-AI/winc.git "$WINC_DIR"
fi

if [[ "$DO_REVERT" -eq 1 ]]; then
  git -C "$WINC_DIR" apply --reverse --check "$PATCH_FILE"
  git -C "$WINC_DIR" apply --reverse "$PATCH_FILE"
  echo "补丁已回滚。"
  exit 0
fi

git -C "$WINC_DIR" apply --check "$PATCH_FILE"
git -C "$WINC_DIR" apply "$PATCH_FILE"
echo "补丁应用成功！"

if [[ "$DO_BUILD" -eq 1 ]]; then
  echo "正在构建 Winc (release)..."
  (cd "$WINC_DIR" && cargo build --release)
  echo "构建完成：${WINC_DIR}/target/release/winc"
fi
