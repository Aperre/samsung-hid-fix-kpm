#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <output.zip> <ko-file-or-dir> [more .ko files or dirs...]" >&2
    exit 2
fi

OUTPUT_ZIP="$1"
shift

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$OUTPUT_ZIP" != /* ]]; then
    OUTPUT_ZIP="$PWD/$OUTPUT_ZIP"
fi

PKG_DIR="$(mktemp -d)"
trap 'rm -rf "$PKG_DIR"' EXIT

mkdir -p "$PKG_DIR/ko"

install -m 0644 "$SCRIPT_DIR/module.prop" "$PKG_DIR/module.prop"
install -m 0755 "$SCRIPT_DIR/customize.sh" "$PKG_DIR/customize.sh"
install -m 0755 "$SCRIPT_DIR/service.sh" "$PKG_DIR/service.sh"
install -m 0755 "$SCRIPT_DIR/action.sh" "$PKG_DIR/action.sh"

KO_COUNT=0
for input in "$@"; do
    if [[ -d "$input" ]]; then
        while IFS= read -r -d '' ko; do
            install -m 0644 "$ko" "$PKG_DIR/ko/$(basename -- "$ko")"
            KO_COUNT=$((KO_COUNT + 1))
        done < <(find "$input" -type f -name '*.ko' -print0 | sort -z)
    elif [[ -s "$input" ]]; then
        install -m 0644 "$input" "$PKG_DIR/ko/$(basename -- "$input")"
        KO_COUNT=$((KO_COUNT + 1))
    else
        echo "ERROR: missing or empty input: $input" >&2
        exit 1
    fi
done

if [[ "$KO_COUNT" -eq 0 ]]; then
    echo "ERROR: no .ko files found to package" >&2
    exit 1
fi

mkdir -p "$(dirname -- "$OUTPUT_ZIP")"
rm -f "$OUTPUT_ZIP"
(
    cd "$PKG_DIR"
    zip -q -r "$OUTPUT_ZIP" module.prop customize.sh service.sh action.sh ko
)

echo "Packaged $KO_COUNT kernel module(s) into $OUTPUT_ZIP"
