#!/bin/bash
# Generates ElementX.xcodeproj with the Select wrapper.
#
#   bootstrap.sh            regenerate the project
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

case "${1:-}" in
    git)
        shift
        reset_project
        status=0
        git "$@" || status=$?
        generate_project
        exit "$status"
        ;;
    reset)
        reset_project
        ;;
    "")
        generate_project
        ;;
    *)
        echo "usage: $0 [reset | git <args>]" >&2
        exit 64
        ;;
esac
