#!/bin/bash
# Downloads the Phosphor icons listed in Select/DesignSystem/icons.txt (official SVGs of @phosphor-icons/core commit 2b75f3ad12b4, MIT)
# into Select/Resources/SelectIcons.xcassets as template vector images. Unlisted image sets are removed.
#
#   fetch-icons.sh            download missing icons, drop unlisted ones
#   fetch-icons.sh --check    fail when the catalog doesn't match the list (no network)
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LIST="$REPO_ROOT/Select/DesignSystem/icons.txt"
CATALOG="$REPO_ROOT/Select/Resources/SelectIcons.xcassets"
NAMESPACE="$CATALOG/SelectIcons"
SOURCE="https://raw.githubusercontent.com/phosphor-icons/core/2b75f3ad12b420c9504ef05df8d2564a28f8500e/assets"

icons() {
    grep -vE '^\s*(#|$)' "$LIST" | sort -u
}

# The folder of the icon's weight: the official names of all but Regular end with it.
weight() {
    case "$1" in
        *-fill) echo fill ;;
        *-bold) echo bold ;;
        *) echo regular ;;
    esac
}

existing() {
    find "$NAMESPACE" -maxdepth 1 -name '*.imageset' -exec basename {} .imageset \; 2>/dev/null | sort -u
}

if [ "${1:-}" = "--check" ]; then
    if [ "$(icons)" != "$(existing)" ]; then
        echo "✗ SelectIcons.xcassets не совпадает с icons.txt: запустите Select/Tools/fetch-icons.sh" >&2
        diff <(icons) <(existing) >&2 || true
        exit 1
    fi
    exit 0
fi

mkdir -p "$NAMESPACE"
printf '{\n  "info" : {\n    "author" : "xcode",\n    "version" : 1\n  }\n}\n' > "$CATALOG/Contents.json"
printf '{\n  "info" : {\n    "author" : "xcode",\n    "version" : 1\n  },\n  "properties" : {\n    "provides-namespace" : true\n  }\n}\n' > "$NAMESPACE/Contents.json"

for name in $(existing); do
    if ! icons | grep -qxF "$name"; then
        rm -rf "$NAMESPACE/$name.imageset"
    fi
done

for name in $(icons); do
    set="$NAMESPACE/$name.imageset"
    [ -f "$set/$name.svg" ] && continue
    mkdir -p "$set"
    curl -sSfL -o "$set/$name.svg" "$SOURCE/$(weight "$name")/$name.svg"
    cat > "$set/Contents.json" <<JSON
{
  "images" : [
    {
      "filename" : "$name.svg",
      "idiom" : "universal"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  },
  "properties" : {
    "preserves-vector-representation" : true,
    "template-rendering-intent" : "template"
  }
}
JSON
done
