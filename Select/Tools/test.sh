#!/bin/bash
# The single entry point for Select tests (plan D5). Exit code 0 only when everything passed.
#
#   test.sh fast [--record] [--coverage]   unit + snapshot tests, Select/Tools tests, lint, test matrix, Figma frames (gate of every step)
#   test.sh ui [--scenario X] [--record]   SelectUITests (1 retry) + SelectAccessibilityTests; --scenario runs one UI scenario
#   test.sh fork [--strict]                upstream edits registry, untouched upstream generated files, tag freshness
#   test.sh upstream                       upstream unit + preview tests and AppLockTests, built without Select
#   test.sh e2e                            SelectE2ETests against the running stand (Select/TestEnv/docker-compose.yml)
#   test.sh all [--with-e2e]               fast + strict matrix and Figma frames + ui + fork --strict + upstream (+ e2e)
#
# Overrides for the self-check (AC-T1): TEST_SH_UPSTREAM_CMD replaces the upstream unit test command;
# TEST_RUNNER_SELECT_TEST_SELFCHECK=1 enables a failing self-check test in the unit and UI suites;
# SELECT_TOOLS_BIN_DIR runs prebuilt Select/Tools binaries instead of `swift run`.
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"
# Absolute, because the levels run after `cd "$REPO_ROOT"`.
SELF="$REPO_ROOT/Select/Tools/test.sh"
export PATH="$PATH:/opt/homebrew/bin"

OS_VERSION="27.2"
SE_DEVICE="iPhone SE (3rd generation)"
SE_TYPE="com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation"
PHONE_DEVICE="iPhone 17"
PHONE_TYPE="com.apple.CoreSimulator.SimDeviceType.iPhone-17"
# A simulator of its own: it trusts the stand's CA, and every run starts without the app and its keychain.
E2E_DEVICE="Select e2e iPhone 17"

record=false
coverage=false
strict=false
with_e2e=false
scenario=""

failures=()

fail() {
    failures+=("$1")
    echo "❌ $1" >&2
}

section() {
    printf '\n▶ %s\n' "$1"
}

finish() {
    if [ "${#failures[@]}" -eq 0 ]; then
        printf '\n✅ test.sh %s: всё зелёное\n' "$1"
        return 0
    fi
    printf '\n❌ test.sh %s: упало — %s\n' "$1" "${failures[*]}" >&2
    return 1
}

# Prebuilt binaries in SELECT_TOOLS_BIN_DIR (the self-check), otherwise `swift run`.
select_tools() {
    if [ -n "${SELECT_TOOLS_BIN_DIR:-}" ]; then
        "$SELECT_TOOLS_BIN_DIR/$1" "${@:2}"
    else
        swift run --quiet --package-path Select/Tools "$@"
    fi
}

upstream_tools() {
    swift run --quiet tools "$@"
}

ensure_project() {
    if [ ! -f ElementX.xcodeproj/xcshareddata/xcschemes/SelectUnitTests.xcscheme ]; then
        Select/Tools/bootstrap.sh generate
    fi
}

# run_tests <scheme> <device> <device type> [extra run-tests arguments…]
run_tests() {
    local scheme="$1" device="$2" type="$3"
    shift 3
    if [ "$record" = true ]; then
        export TEST_RUNNER_RECORD_FAILURES=true
    fi
    upstream_tools ci run-tests --scheme "$scheme" --device "$device" --os-version "$OS_VERSION" \
        --create-simulator-name "$device" --create-simulator-type "$type" "$@"
}

# Warns, or fails with --strict, when HEAD isn't on one of the two newest release tags (AC-F6).
check_tag_freshness() {
    local current newest
    current="$(git describe --tags --abbrev=0 --match 'release/*' HEAD 2>/dev/null)"
    newest="$(git tag -l 'release/*' --sort=-v:refname | head -2)"
    if printf '%s\n' "$newest" | grep -qxF "$current"; then
        echo "Тег: $current — среди двух новейших."
        return 0
    fi
    echo "⚠️ Тег $current старше двух новейших ($(echo "$newest" | tr '\n' ' ')): пора синкать (sync-upstream.sh)." >&2
    [ "$strict" = false ]
}

coverage_report() {
    local arguments=(--result-bundle test_output/SelectUnitTests.xcresult --config Select/Tests/coverage.yml)
    if [ "$coverage" = true ]; then
        arguments+=(--verbose)
    fi
    select_tools coverage-report "${arguments[@]}"
}

# Each `// violation: <rule>` line of the fixtures must trip exactly that Select token rule, and nothing else may (AC-C2).
check_lint_fixture() {
    local fixture expected actual status=0
    while IFS= read -r fixture; do
        expected="$(grep -n '// violation:' "$fixture" | sed -E 's/^([0-9]+):.*violation: ([a-z_]+).*/\1 \2/' | sort)"
        actual="$(swiftlint lint --quiet --config Select/.swiftlint.yml --reporter csv "$fixture" | awk -F, 'NR > 1 { print $2, $NF }' | sort)"
        if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
            printf '%s\nОжидалось:\n%s\nПолучено:\n%s\n' "$fixture" "$expected" "$actual" >&2
            status=1
        fi
    done < <(find Select/Tools/LintFixtures -name '*.swift' | sort)
    return "$status"
}

level_fast() {
    ensure_project

    section "Генераты Select актуальны"
    select_tools generate-replaced-views --check || fail "generate-replaced-views"
    select_tools generate-tokens --check || fail "generate-tokens"
    select_tools generate-contract-examples --check || fail "generate-contract-examples"
    Select/Tools/fetch-icons.sh --check || fail "icons"

    section "Контракт сервера (AC-S1)"
    Select/Tools/sync-contract.sh --verify || fail "контракт: копия не совпадает с backend-api.lock"
    Select/Tools/sync-contract.sh --check

    section "SelectUnitTests"
    run_tests SelectUnitTests "$SE_DEVICE" "$SE_TYPE" || fail "SelectUnitTests"
    if [ -d test_output/SelectUnitTests.xcresult ]; then
        coverage_report || fail "coverage"
    fi

    section "SelectPreviewTests"
    run_tests SelectPreviewTests "$SE_DEVICE" "$SE_TYPE" || fail "SelectPreviewTests"

    section "Select/Tools"
    swift test --quiet --package-path Select/Tools || fail "Select/Tools tests"

    section "SwiftLint"
    # An explicit file list: given a directory, SwiftLint 0.65 also lints the parent config's `included`.
    find Select/Sources -name '*.swift' -print0 | xargs -0 swiftlint lint --quiet --strict --config Select/.swiftlint.yml || fail "swiftlint"

    section "Правила токенов SwiftLint (фикстура)"
    check_lint_fixture || fail "swiftlint fixture"

    section "SwiftFormat"
    swiftformat Select --lint --quiet || fail "swiftformat"

    section "Матрица тестов"
    select_tools check-test-matrix || fail "check-test-matrix"

    section "Кадры Figma (AC-C1)"
    select_tools figma-coverage-check || fail "figma-coverage-check"

    section "Свежесть тега"
    check_tag_freshness

    finish fast
}

# The XCUITest class that declares `test<Scenario>`.
scenario_test_name() {
    local method="test$(printf '%s' "${scenario:0:1}" | tr '[:lower:]' '[:upper:]')${scenario:1}"
    local file
    file="$(grep -rl "func $method(" Select/UITests/Sources)" || { echo "Нет UI-теста $method для сценария $scenario" >&2; return 1; }
    local class
    class="$(grep -m1 -oE 'class [A-Za-z0-9_]+' "$file" | awk '{print $2}')"
    printf '%s/%s' "$class" "$method"
}

level_ui() {
    ensure_project

    if [ -n "$scenario" ]; then
        local test_name
        test_name="$(scenario_test_name)" || { fail "сценарий $scenario"; finish "ui --scenario $scenario"; return; }
        section "SelectUITests: $test_name"
        run_tests SelectUITests "$PHONE_DEVICE" "$PHONE_TYPE" --retries 1 --test-name "$test_name" || fail "SelectUITests/$test_name"
        finish "ui --scenario $scenario"
        return
    fi

    section "SelectUITests"
    run_tests SelectUITests "$PHONE_DEVICE" "$PHONE_TYPE" --retries 1 || fail "SelectUITests"

    section "SelectAccessibilityTests"
    run_tests SelectAccessibilityTests "$PHONE_DEVICE" "$PHONE_TYPE" || fail "SelectAccessibilityTests"

    finish ui
}

level_fork() {
    if [ "$strict" = true ]; then
        git fetch --quiet upstream develop --tags || fail "git fetch upstream"
    fi

    section "check-upstream-edits"
    select_tools check-upstream-edits || fail "check-upstream-edits"

    section "Генераты upstream не изменены (AC-F7)"
    local merge_base
    merge_base="$(git merge-base HEAD upstream/develop)"
    if git diff --quiet "$merge_base" HEAD -- ElementX.xcodeproj \
        PreviewTests/Sources/GeneratedPreviewTests.swift \
        AccessibilityTests/Sources/GeneratedAccessibilityTests.swift \
        ElementX/Sources/Other/TestablePreview/TestablePreviewsDictionary.swift \
        ElementX/Sources/Mocks/Generated \
        ElementX/Sources/Generated; then
        echo "Не изменены."
    else
        fail "изменены закоммиченные генераты upstream"
    fi

    section "Свежесть тега (AC-F6)"
    check_tag_freshness || fail "тег устарел"

    finish "fork"
}

level_upstream() {
    # Plain upstream project (no Select, no brand), so the upstream snapshots stay comparable.
    trap 'Select/Tools/bootstrap.sh generate' EXIT
    Select/Tools/bootstrap.sh reset
    local shim=".select-upstream-xcodegen.yml"
    # Only drops local nested AGENTS.md files from the bundle; everything else is the upstream project.
    printf 'include:\n  - path: project.yml\noptions:\n  fileTypes:\n    md:\n      buildPhase: none\n' > "$shim"
    xcodegen --quiet --spec "$shim" --project .
    local status=$?
    rm -f "$shim"
    [ "$status" -eq 0 ] || { fail "xcodegen (upstream)"; finish upstream; return; }

    section "Upstream unit + preview tests"
    if [ -n "${TEST_SH_UPSTREAM_CMD:-}" ]; then
        bash -c "$TEST_SH_UPSTREAM_CMD" || fail "upstream unit tests"
    else
        upstream_tools ci unit-tests --english-only-previews || fail "upstream unit tests"
    fi

    if [ -z "${TEST_SH_UPSTREAM_CMD:-}" ]; then
        section "Upstream UITests/AppLockTests"
        upstream_tools ci run-tests --scheme UITests --device "$PHONE_DEVICE" --os-version "$OS_VERSION" \
            --create-simulator-name "$PHONE_DEVICE" --create-simulator-type "$PHONE_TYPE" --test-name AppLockTests \
            || fail "upstream AppLockTests"
    fi

    finish upstream
}

# The stand needs its names in /etc/hosts (once, with sudo, by the developer) and its containers running.
check_stand() {
    local ca="$1/deploy/e2e/ca/root.crt" host url status
    for host in select.test matrix.select.test api.select.test rtc.select.test; do
        if ! dscacheutil -q host -a name "$host" | grep -qx 'ip_address: 127.0.0.1'; then
            echo "Добавьте в /etc/hosts: 127.0.0.1 select.test matrix.select.test api.select.test rtc.select.test" >&2
            fail "e2e: $host не указывает на 127.0.0.1"
            return 1
        fi
    done
    for url in https://matrix.select.test/_matrix/client/versions https://api.select.test/health; do
        # Containers that are still starting answer 502 for a while; a refused connection means there is no stand.
        for _ in {1..30}; do
            curl --silent --fail --max-time 5 --cacert "$ca" --output /dev/null "$url"
            status=$?
            if [ "$status" -eq 0 ] || [ "$status" -eq 7 ]; then break; fi
            sleep 2
        done
        if [ "$status" -ne 0 ]; then
            echo "Поднимите стенд: docker compose -f Select/TestEnv/docker-compose.yml up -d --build --wait" >&2
            fail "e2e: стенд не поднят ($url не отвечает)"
            return 1
        fi
    done
}

# Boots the e2e simulator, creating it once, takes the app and its keychain out, and makes it trust the stand's CA
# (ATS allows only HTTPS). Erasing it instead would cost a first boot, minutes of system indexing, on every run.
prepare_e2e_simulator() {
    local udid
    udid="$(xcrun simctl list devices "iOS $OS_VERSION" available | sed -nE "s/^ *$E2E_DEVICE \\(([0-9A-F-]+)\\).*/\\1/p" | head -1)"
    if [ -z "$udid" ]; then
        udid="$(xcrun simctl create "$E2E_DEVICE" "$PHONE_TYPE" "com.apple.CoreSimulator.SimRuntime.iOS-${OS_VERSION/./-}")" || return 1
    fi
    xcrun simctl bootstatus "$udid" -b > /dev/null || return 1
    xcrun simctl uninstall "$udid" com.selectmessenger.app
    # The keychain outlives the app and holds the stand's CA too.
    xcrun simctl keychain "$udid" reset && "$1/scripts/trust-ca.sh" "$udid"
}

level_e2e() {
    local server_dir="${SELECT_SERVER_DIR:-../select-server}" seed
    if ! server_dir="$(cd "$server_dir" 2>/dev/null && pwd)"; then
        fail "e2e: нет каталога select-server (SELECT_SERVER_DIR)"
        finish e2e
        return
    fi

    section "Стенд"
    check_stand "$server_dir" || { finish e2e; return; }
    echo "Отвечает."

    section "Данные стенда (seed.py)"
    # From the server directory: the script runs in its uv project.
    if ! seed="$(cd "$server_dir" && scripts/seed.py --post-manager-message)"; then
        fail "e2e: seed.py"
        finish e2e
        return
    fi
    export TEST_RUNNER_SELECT_E2E_SEED="$(printf '%s' "$seed" | tr -d '\n')"

    section "Симулятор «${E2E_DEVICE}»"
    prepare_e2e_simulator "$server_dir" || { fail "e2e: симулятор"; finish e2e; return; }

    section "SelectE2ETests"
    ensure_project
    run_tests SelectE2ETests "$E2E_DEVICE" "$PHONE_TYPE" || fail "SelectE2ETests"

    finish e2e
}

level_all() {
    local status=0
    "$SELF" fast || status=1
    (section "Матрица тестов (--strict)"; select_tools check-test-matrix --strict) || { status=1; fail "check-test-matrix --strict"; }
    (section "Кадры Figma (--strict)"; select_tools figma-coverage-check --strict) || { status=1; fail "figma-coverage-check --strict"; }
    "$SELF" ui || status=1
    "$SELF" fork --strict || status=1
    "$SELF" upstream || status=1
    if [ "$with_e2e" = true ]; then
        "$SELF" e2e || status=1
    fi
    [ "$status" -eq 0 ] && finish all
}

usage() {
    sed -n '2,13p' "$SELF" | sed 's/^# \{0,1\}//' >&2
    exit 64
}

level="${1:-}"
[ -n "$level" ] || usage
shift
while [ "$#" -gt 0 ]; do
    case "$1" in
        --record) record=true ;;
        --coverage) coverage=true ;;
        --strict) strict=true ;;
        --with-e2e) with_e2e=true ;;
        --scenario) shift; scenario="${1:-}"; [ -n "$scenario" ] || usage ;;
        *) usage ;;
    esac
    shift
done

case "$level" in
    fast) level_fast ;;
    ui) level_ui ;;
    fork) level_fork ;;
    upstream) level_upstream ;;
    e2e) level_e2e ;;
    all) level_all ;;
    *) usage ;;
esac
