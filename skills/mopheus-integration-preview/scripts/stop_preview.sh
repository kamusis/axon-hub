#!/usr/bin/env bash
# stop_preview.sh — Cleanly stop preview backend, frontend, and wt-preview-test daemon
# without touching the host's default CLI/daemon, selfhost stack, or shared Postgres container.
set -eo pipefail

export MOPHEUS_DAEMON_PROFILE_SCOPED=true

export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
    \. "$NVM_DIR/nvm.sh"
fi
for node_bin in "$HOME"/.nvm/versions/node/*/bin; do
    if [ -d "$node_bin" ]; then
        export PATH="$node_bin:$PATH"
    fi
done
export PATH="$HOME/.local/bin:$HOME/.local/share/pnpm:$HOME/Library/pnpm:/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/go/bin:/usr/local/bin:$HOME/go/bin:$PATH"

TARGET_DIR="${1:-$PWD}"
PREVIEW_DIR=""

if [ -d "$TARGET_DIR" ]; then
    TARGET_REAL="$(cd "$TARGET_DIR" && pwd -P)"
    if git -C "$TARGET_REAL" rev-parse --git-common-dir >/dev/null 2>&1; then
        COMMON_DIR="$(git -C "$TARGET_REAL" rev-parse --path-format=absolute --git-common-dir)"
        PRIMARY_REPO="$(cd "$COMMON_DIR/.." && pwd -P)"
        if [ -d "$PRIMARY_REPO/.worktrees/preview-test" ]; then
            PREVIEW_DIR="$(cd "$PRIMARY_REPO/.worktrees/preview-test" && pwd -P)"
        fi
    elif [ "$(basename "$TARGET_REAL")" = "preview-test" ]; then
        PREVIEW_DIR="$TARGET_REAL"
    fi
fi

if [ -n "$PREVIEW_DIR" ] && [ -f "$PREVIEW_DIR/.env.worktree" ]; then
    set -a
    # shellcheck disable=SC1091
    source "$PREVIEW_DIR/.env.worktree"
    set +a
fi

BACKEND_PORT="${BACKEND_PORT:-8230}"
FRONTEND_PORT="${FRONTEND_PORT:-3230}"
MOPHEUS_PROFILE="${MOPHEUS_PROFILE:-wt-preview-test}"

# Guard against ever targeting the default/production profile.
if [ -z "$MOPHEUS_PROFILE" ] || [ "$MOPHEUS_PROFILE" = "default" ]; then
    echo "ERROR: Refusing to stop non-preview profile: '${MOPHEUS_PROFILE:-<empty>}'" >&2
    exit 1
fi

kill_port() {
    local port="$1"
    if command -v fuser >/dev/null 2>&1; then
        fuser -k "${port}/tcp" >/dev/null 2>&1 || true
    fi
    local pids
    pids="$(lsof -nP -tiTCP:"$port" -sTCP:LISTEN 2>/dev/null || true)"
    if [ -n "$pids" ]; then
        # shellcheck disable=SC2086
        kill -9 $pids 2>/dev/null || true
    fi
}

stop_pid_gracefully() {
    local pid="$1"
    if [ -z "$pid" ] || ! [[ "$pid" =~ ^[0-9]+$ ]]; then
        return 0
    fi
    if ! kill -0 "$pid" 2>/dev/null; then
        return 0
    fi
    kill -TERM "$pid" 2>/dev/null || true
    for _ in $(seq 1 15); do
        if ! kill -0 "$pid" 2>/dev/null; then
            return 0
        fi
        sleep 0.2
    done
    kill -9 "$pid" 2>/dev/null || true
}

stop_preview_daemon() {
    local profile="$1"
    local profile_dir="$HOME/.mopheus/profiles/$profile"

    # 1. Try graceful/forced CLI stop if preview binary is available.
    if [ -n "$PREVIEW_DIR" ] && [ -x "$PREVIEW_DIR/server/bin/mopheus" ]; then
        MOPHEUS_DAEMON_PROFILE_SCOPED=true \
            "$PREVIEW_DIR/server/bin/mopheus" daemon stop --profile "$profile" --force 2>/dev/null || true
    fi

    # 2. Fallback via profile daemon.pid, verifying cmdline belongs to this preview profile.
    if [ -f "$profile_dir/daemon.pid" ]; then
        local pid
        pid="$(tr -d '[:space:]' < "$profile_dir/daemon.pid" 2>/dev/null || true)"
        if [ -n "$pid" ] && [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
            local cmdline
            cmdline="$(ps -p "$pid" -o args= 2>/dev/null || true)"
            if [[ "$cmdline" == *"--profile $profile"* || "$cmdline" == *"--profile=$profile"* ]]; then
                stop_pid_gracefully "$pid"
            fi
        fi
        rm -f "$profile_dir/daemon.pid" "$profile_dir/daemon.port"
    fi

    # 3. Sweep any remaining orphan daemon process explicitly bound to this preview profile.
    local orphan_pids
    orphan_pids="$(ps -eo pid=,args= 2>/dev/null | awk -v prof="$profile" '
        /mopheus/ && /daemon start/ && (index($0, "--profile " prof) > 0 || index($0, "--profile=" prof) > 0) {
            # Ensure profile token is not a prefix of another profile name
            if ($0 ~ ("--profile[= ]" prof "([[:space:]]|$)")) print $1
        }
    ' || true)"
    if [ -n "$orphan_pids" ]; then
        local opid
        for opid in $orphan_pids; do
            stop_pid_gracefully "$opid"
        done
    fi
}

echo "==> Stopping preview daemon (profile: ${MOPHEUS_PROFILE})..."
stop_preview_daemon "$MOPHEUS_PROFILE"

echo "==> Stopping preview backend (:${BACKEND_PORT}) & frontend (:${FRONTEND_PORT})..."
if command -v systemctl >/dev/null 2>&1 && systemctl --user is-system-running >/dev/null 2>&1; then
    systemctl --user stop mopheus-preview-backend.service mopheus-preview-frontend.service 2>/dev/null || true
    systemctl --user reset-failed mopheus-preview-backend.service mopheus-preview-frontend.service 2>/dev/null || true
fi

if [ -n "$PREVIEW_DIR" ]; then
    for pf in "$PREVIEW_DIR/backend.pid" "$PREVIEW_DIR/frontend.pid"; do
        if [ -f "$pf" ]; then
            pid="$(tr -d '[:space:]' < "$pf" 2>/dev/null || true)"
            stop_pid_gracefully "$pid"
            rm -f "$pf"
        fi
    done
fi

kill_port "$BACKEND_PORT"
kill_port "$FRONTEND_PORT"

echo "✓ Mopheus preview stopped (backend :${BACKEND_PORT}, frontend :${FRONTEND_PORT}, daemon [${MOPHEUS_PROFILE}])."
