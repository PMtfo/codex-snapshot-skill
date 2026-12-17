#!/usr/bin/env bash
# install.sh - 一键安装 codex-snapshot-skill 到三端 Agent skill 目录
# 用 symlink, 改一份三端同步

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_DIR="$SCRIPT_DIR/skills"

info() { echo "[install] $*"; }
warn() { echo "[install][WARN] $*" >&2; }
err()  { echo "[install][ERR] $*"  >&2; }

# ===== 1. 校验依赖 =====
info "校验依赖..."

if [[ "$(uname)" != "Darwin" ]]; then
    err "只支持 macOS, 当前是 $(uname)"
    exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
    err "找不到 python3, 请先装"
    exit 1
fi

PY_VER=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')
info "  Python: $PY_VER (要求 >= 3.8)"

if [[ ! -d /Applications/Codex.app ]]; then
    warn "  Codex.app 没装在 /Applications/Codex.app, skill 仍可装, 但跑起来会报错"
else
    APP_VER=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" /Applications/Codex.app/Contents/Info.plist 2>/dev/null || echo "unknown")
    info "  Codex.app: $APP_VER"
fi

if ! command -v sqlite3 >/dev/null 2>&1; then
    err "找不到 sqlite3 CLI"
    exit 1
fi

if ! command -v git >/dev/null 2>&1; then
    warn "  git 没装, 但本 skill 不强依赖, 可忽略"
fi

# Validate before linking. The repository already tracks executable bits.
if [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--dry-run" ) ]]; then
    err "用法: bash install.sh [--dry-run]"
    exit 2
fi
python3 -B - "$SKILLS_DIR/codex-snapshot/scripts" <<'PYTHON'
import sys
sys.path.insert(0, sys.argv[1])
import _common, snapshot, restore, list as _list, show, delete, account_switch
PYTHON

for target_dir in "$HOME/.claude/skills" "$HOME/.codex/skills" "$HOME/.cursor/agent-shared/skills"; do
    for skill in codex-snapshot ccc-syn-skill; do
        src="$SKILLS_DIR/$skill"
        dst="$target_dir/$skill"
        if [[ ! -f "$src/SKILL.md" ]]; then
            err "缺少 $src/SKILL.md"
            exit 1
        elif [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
            info "已连接 $dst"
        elif [[ -e "$dst" || -L "$dst" ]]; then
            warn "保留已有目录或其他来源的链接 $dst"
        elif [[ "${1:-}" == "--dry-run" ]]; then
            info "将连接 $dst -> $src"
        else
            mkdir -p "$target_dir"
            ln -s "$src" "$dst"
            info "已连接 $dst -> $src"
        fi
    done
done
printf '[install] 离线自检可运行 bash %q\n' "$SKILLS_DIR/codex-snapshot/tests/smoke.sh"
