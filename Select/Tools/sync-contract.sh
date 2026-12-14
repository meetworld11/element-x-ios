#!/bin/bash
# Keeps the client copy of the select-server contract (plan P3.1, AC-S1). The server owns the contract (server plan D6).
#
#   sync-contract.sh [<ref>]   copy backend-api.yaml, test-api.yaml and backend-api.lock from $SELECT_SERVER_DIR/contract
#                              at a git ref of select-server (its working tree when omitted), then --verify
#   sync-contract.sh --verify  the copies match backend-api.lock (sha256 and version); ≠ 0 otherwise (test.sh fast)
#   sync-contract.sh --check   warns, exit 0, when the copies differ from $SELECT_SERVER_DIR/contract (test.sh fast)
#
# $SELECT_SERVER_DIR defaults to ../select-server next to this repository. internal-api.yaml is never copied.
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"
SERVER_DIR="${SELECT_SERVER_DIR:-$REPO_ROOT/../select-server}"
if [ -d "$SERVER_DIR" ]; then
    SERVER_DIR="$(cd "$SERVER_DIR" && pwd)"
fi

LOCK="Select/Docs/backend-api.lock"
# The lock lists the server file names; this is where each one lives in the client.
FILES=("backend-api.yaml:Select/Docs/backend-api.yaml" "test-api.yaml:Select/TestEnv/test-api.yaml")

usage() {
    sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//' >&2
    exit 64
}

sha256() {
    shasum -a 256 "$1" | cut -d ' ' -f 1
}

# The `version:` of the top-level `info:` block.
info_version() {
    awk '/^info:/ {in_info = 1; next} in_info && /^[^ ]/ {exit} in_info && $1 == "version:" {print $2; exit}' "$1"
}

verify() {
    [ -f "$LOCK" ] || { echo "❌ Нет $LOCK: запустите sync-contract.sh" >&2; return 1; }
    local status=0 entry name path expected
    for entry in "${FILES[@]}"; do
        name="${entry%%:*}"
        path="${entry#*:}"
        expected="$(awk -v name="$name" '$2 == name { print $1 }' "$LOCK")"
        if [ -z "$expected" ]; then
            echo "❌ $LOCK: нет строки для $name" >&2
            status=1
        elif [ ! -f "$path" ]; then
            echo "❌ Нет $path" >&2
            status=1
        elif [ "$(sha256 "$path")" != "$expected" ]; then
            echo "❌ $path не совпадает с $LOCK: копию правят только через sync-contract.sh" >&2
            status=1
        fi
    done
    local locked
    locked="$(sed -n 's/^# select-server contract version //p' "$LOCK")"
    if [ -f Select/Docs/backend-api.yaml ] && [ "$locked" != "$(info_version Select/Docs/backend-api.yaml)" ]; then
        echo "❌ Версия в $LOCK ($locked) не совпадает с info.version backend-api.yaml" >&2
        status=1
    fi
    [ "$status" -eq 0 ] && echo "Контракт $locked: копии совпадают с $LOCK."
    return "$status"
}

check() {
    if [ ! -d "$SERVER_DIR/contract" ]; then
        echo "⚠️ Нет $SERVER_DIR/contract (SELECT_SERVER_DIR): копию контракта не с чем сравнить." >&2
        return 0
    fi
    local stale=() entry name path
    for entry in "${FILES[@]}" "backend-api.lock:$LOCK"; do
        name="${entry%%:*}"
        path="${entry#*:}"
        cmp --silent "$SERVER_DIR/contract/$name" "$path" || stale+=("$path")
    done
    if [ "${#stale[@]}" -eq 0 ]; then
        echo "Копия контракта совпадает с $SERVER_DIR/contract."
    else
        echo "⚠️ Копия контракта отстала от $SERVER_DIR/contract: ${stale[*]}. Обновите: Select/Tools/sync-contract.sh <тег select-server>" >&2
    fi
    return 0
}

# copy_from <ref|""> <server file name> <client path>
copy_from() {
    local ref="$1" name="$2" path="$3"
    mkdir -p "$(dirname "$path")"
    if [ -n "$ref" ]; then
        git -C "$SERVER_DIR" show "$ref:contract/$name" > "$path.tmp" || { rm -f "$path.tmp"; return 1; }
    else
        cp "$SERVER_DIR/contract/$name" "$path.tmp" || { rm -f "$path.tmp"; return 1; }
    fi
    mv "$path.tmp" "$path"
}

sync() {
    local ref="$1" entry
    [ -d "$SERVER_DIR/contract" ] || { echo "❌ Нет $SERVER_DIR/contract (SELECT_SERVER_DIR)" >&2; return 1; }
    for entry in "${FILES[@]}" "backend-api.lock:$LOCK"; do
        copy_from "$ref" "${entry%%:*}" "${entry#*:}" || { echo "❌ Не удалось взять contract/${entry%%:*} из $SERVER_DIR${ref:+ @ $ref}" >&2; return 1; }
    done
    echo "Контракт скопирован из $SERVER_DIR${ref:+ @ $ref}."
    verify
}

case "${1:-}" in
    --verify) [ "$#" -eq 1 ] || usage; verify ;;
    --check) [ "$#" -eq 1 ] || usage; check ;;
    -*) usage ;;
    *) [ "$#" -le 1 ] || usage; sync "${1:-}" ;;
esac
