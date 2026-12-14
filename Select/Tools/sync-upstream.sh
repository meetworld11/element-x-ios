#!/bin/bash
# Merges an upstream release tag into a `sync/<tag>` branch and writes the report to Select/Sync/<tag>.md.
# It never commits: review the report, resolve what's left, then commit the merge yourself.
#
#   sync-upstream.sh <tag> [--no-build]   steps 1–7
#   sync-upstream.sh --continue <tag>     after resolving conflicts in hook lines and `git add`: steps 4–7
#
# Steps: 1 reset the generated project, fetch tags · 2 branch + `git merge --no-commit` · 3 conflict-check ·
# 4 check-upstream-edits on the staged merge · 5 drift-report · 6 bootstrap.sh · 7 build and tests (test.sh fast).
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"
export PATH="$PATH:/opt/homebrew/bin"
# Our git switch/merge must not trigger the post-checkout/post-merge regeneration; step 6 regenerates once.
export SELECT_SKIP_REGENERATE=1

usage() {
    echo "usage: $0 <tag> [--no-build] | $0 --continue <tag> [--no-build]" >&2
    exit 64
}

continue_merge=false
build=true
tag=""
for argument in "$@"; do
    case "$argument" in
        --continue) continue_merge=true ;;
        --no-build) build=false ;;
        -*) usage ;;
        *) tag="$argument" ;;
    esac
done
[ -n "$tag" ] || usage

tools() {
    swift run --quiet --package-path Select/Tools "$@"
}

mkdir -p Select/Sync
report="Select/Sync/${tag//\//-}.md"
failed=false

record() {
    printf '%s\n' "$@" >> "$report"
}

# Runs a step, keeps its output in the report and remembers a failure.
run_step() {
    local title="$1"
    shift
    local output status
    output="$("$@" 2>&1)"
    status=$?
    record "" "## $title" "" '```' "$output" '```' ""
    if [ "$status" -eq 0 ]; then
        record "Результат: ✅"
    else
        record "Результат: ❌ (код $status)"
        failed=true
    fi
    return "$status"
}

if [ "$continue_merge" = false ]; then
    # 1. The generated project is an artifact; it must not block the merge.
    Select/Tools/bootstrap.sh reset || exit 1
    if ! git diff --quiet || ! git diff --cached --quiet; then
        echo "Рабочее дерево не чистое: закоммитьте или уберите изменения перед синком." >&2
        exit 1
    fi
    git fetch upstream --tags --quiet || exit 1
    git rev-parse --verify --quiet "$tag^{commit}" > /dev/null || { echo "Нет тега $tag" >&2; exit 1; }

    from="$(git describe --tags --abbrev=0 --match 'release/*' HEAD)" || { echo "HEAD не на релизном теге release/*" >&2; exit 1; }
    printf '# Синк %s\n\nОт: `%s` · ветка: `sync/%s` · %s\n' "$tag" "$from" "$tag" "$(date '+%Y-%m-%d %H:%M')" > "$report"

    # 2.
    git switch --quiet -c "sync/$tag" || exit 1
    # The post-checkout hook regenerates the project; a dirty project would block the merge.
    Select/Tools/bootstrap.sh reset || exit 1
    merge_output="$(git merge --no-ff --no-commit "$tag" 2>&1)"
    merge_status=$?
    conflicts="$(git diff --name-only --diff-filter=U)"
    if [ "$merge_status" -ne 0 ] && [ -z "$conflicts" ]; then
        record "" "## 2. git merge" "" '```' "$merge_output" '```' "" "Результат: ❌ мерж не начался"
        echo "git merge $tag не выполнен: см. $report" >&2
        exit 1
    fi

    # 3.
    if [ -n "$conflicts" ]; then
        run_step "3. conflict-check" tools conflict-check
        run_step "5. drift-report" tools drift-report --from "$from" --to "$tag"
        record "" "Остались конфликты. Разрешите их в строках хуков, \`git add\`, затем \`Select/Tools/sync-upstream.sh --continue $tag\`."
        echo "Конфликты: см. $report"
        exit 1
    fi
    record "" "## 3. conflict-check" "" "Конфликтов нет."
    run_step "5. drift-report" tools drift-report --from "$from" --to "$tag"
else
    [ -z "$(git diff --name-only --diff-filter=U)" ] || { echo "Ещё есть неразрешённые конфликты." >&2; exit 1; }
    record "" "# Продолжение синка $tag ($(date '+%Y-%m-%d %H:%M'))"
fi

# 4.
run_step "4. check-upstream-edits (staged merge)" tools check-upstream-edits --base "$tag" --index

# 6.
run_step "6. bootstrap.sh" Select/Tools/bootstrap.sh generate

# 7.
if [ "$build" = true ]; then
    if [ -x Select/Tools/test.sh ]; then
        run_step "7. test.sh fast" Select/Tools/test.sh fast
        record "" "После коммита мержа: \`test.sh fork\`, \`test.sh upstream\`, \`test.sh ui\` (AC-F5)."
    else
        run_step "7. Сборка ElementX" xcodebuild build -quiet -scheme ElementX -destination 'generic/platform=iOS Simulator'
    fi
else
    record "" "## 7. Сборка и тесты" "" "Пропущено (--no-build)."
fi

echo "Отчёт: $report"
[ "$failed" = false ]
