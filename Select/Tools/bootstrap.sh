#!/bin/bash
# Generates ElementX.xcodeproj with the Select wrapper.
#
#   bootstrap.sh            regenerate the project and install the git hooks
#   bootstrap.sh generate   regenerate the project only (called by the post-checkout/post-merge hooks)
#   bootstrap.sh reset      put ElementX.xcodeproj back to the committed upstream state
#   bootstrap.sh git ARGS   reset the project, run `git ARGS`, regenerate (pull/switch/merge with a dirty project)
#
# ElementX.xcodeproj/** is a build artifact in the fork: in git it matches upstream byte for byte,
# so whatever the wrapper changes there is never committed.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"
export PATH="$PATH:/opt/homebrew/bin"

reset_project() {
    # git restore runs the post-checkout hook, whose Select block would regenerate the project right away.
    export SELECT_SKIP_REGENERATE=1
    git restore --source=HEAD --staged --worktree -- ElementX.xcodeproj
    # Only untracked, non-ignored files (our generated Select*.xcscheme); xcuserdata is ignored and stays.
    git ls-files --others --exclude-standard -z -- ElementX.xcodeproj | xargs -0 rm -f --
}

generate_project() {
    # XcodeGen writes some paths (scheme test plans) relative to the root spec's directory, so the root spec
    # has to sit in the repository root. A throwaway shim includes Select/project.yml and is removed afterwards.
    local shim=".select-xcodegen.yml"
    trap 'rm -f "$REPO_ROOT/$shim"' RETURN
    printf 'include:\n  - path: Select/project.yml\n' > "$shim"
    xcodegen --quiet --spec "$shim" --project .
}

# Upstream `.githooks` call ~/.local/elementx_local_dev/<hook> last; we append a guarded block to those personal scripts
# without overwriting them: pre-push runs `test.sh fork` (its exit code blocks the push), post-checkout/post-merge regenerate.
install_git_hooks() {
    git config core.hooksPath .githooks
    
    local directory="$HOME/.local/elementx_local_dev"
    mkdir -p "$directory"
    install_hook_block "$directory/pre-push" \
        'if [ -d "$ELEMENTX_REPO/Select" ]; then "$ELEMENTX_REPO/Select/Tools/test.sh" fork || exit $?; fi'
    for hook in post-checkout post-merge; do
        install_hook_block "$directory/$hook" \
            'if [ -z "${SELECT_SKIP_REGENERATE:-}" ] && [ -x "$ELEMENTX_REPO/Select/Tools/bootstrap.sh" ]; then "$ELEMENTX_REPO/Select/Tools/bootstrap.sh" generate || true; fi'
    done
}

install_hook_block() {
    local script="$1" line="$2" marker="# Select fork (Select/Tools/bootstrap.sh)"
    [ -f "$script" ] || printf '#!/bin/bash\n' > "$script"
    # Replace our previous block (the marker line and the line after it), keep everything else.
    local others
    others="$(awk -v marker="$marker" '$0 == marker { skip = 1; next } skip { skip = 0; next } { print }' "$script")"
    if printf '%s\n' "$others" | grep -qE '^[[:space:]]*exit'; then
        echo "warning: $script contains exit before our block; the Select check may never run" >&2
    fi
    printf '%s\n\n%s\n%s\n' "$others" "$marker" "$line" > "$script"
    chmod +x "$script"
}

case "${1:-}" in
    git)
        shift
        reset_project
        status=0
        # We regenerate once below; skip the hook's regeneration.
        SELECT_SKIP_REGENERATE=1 git "$@" || status=$?
        generate_project
        exit "$status"
        ;;
    reset)
        reset_project
        ;;
    generate)
        generate_project
        ;;
    "")
        generate_project
        install_git_hooks
        ;;
    *)
        echo "usage: $0 [generate | reset | git <args>]" >&2
        exit 64
        ;;
esac
