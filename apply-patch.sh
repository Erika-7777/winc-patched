#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
shopt -s nullglob
PATCH_FILES=("${SCRIPT_DIR}"/patches/*.patch)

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

if [[ ${#PATCH_FILES[@]} -eq 0 ]]; then
  echo "未找到任何补丁文件" >&2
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
  for ((i=${#PATCH_FILES[@]}-1; i>=0; i--)); do
    patch="${PATCH_FILES[$i]}"
    echo "正在回滚补丁: $(basename "$patch") ..."
    git -C "$WINC_DIR" apply --reverse --check "$patch"
    git -C "$WINC_DIR" apply --reverse "$patch"
  done
  echo "全部补丁已回滚。"
  exit 0
fi

for patch in "${PATCH_FILES[@]}"; do
  echo "正在应用补丁: $(basename "$patch") ..."
  git -C "$WINC_DIR" apply --check "$patch"
  git -C "$WINC_DIR" apply "$patch"
done
echo "全部补丁应用成功！"

if [[ "$DO_BUILD" -eq 1 ]]; then
  echo "正在构建 Winc (release)..."
  (cd "$WINC_DIR" && cargo build --release)
  echo "构建完成：${WINC_DIR}/target/release/winc"
fi
