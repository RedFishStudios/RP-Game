#!/usr/bin/env bash
# Static checks for Luau source: luau-lsp type analysis, selene lint, stylua format check.
#
# Usage:
#   bash tools/check.sh                 # check all of src/
#   bash tools/check.sh src/server/Foo  # check specific files/folders
#   QUIET_FORMAT=1 bash tools/check.sh  # skip the stylua --check step
#
# Type analysis needs an up-to-date sourcemap.json so instance-path requires resolve.
# `lync serve` regenerates it whenever files change; if Lync is not running, run it (or `lync build`).
# Exit code is non-zero if any step reports problems.

set -u
cd "$(dirname "$0")/.."

TARGETS=("$@")
if [ ${#TARGETS[@]} -eq 0 ]; then TARGETS=(src); fi

DEFS="tools/types/globalTypes.None.d.luau"
if [ ! -f "$DEFS" ]; then
	echo "Missing $DEFS. Download it with:" >&2
	echo "  curl -sSfL -o $DEFS https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.None.d.luau" >&2
	exit 1
fi

status=0

echo "== luau-lsp analyze"
FILES=$(find "${TARGETS[@]}" -type f \( -name '*.luau' -o -name '*.lua' \) 2>/dev/null)
if [ -n "$FILES" ]; then
	# shellcheck disable=SC2086
	out=$(luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox="$DEFS" $FILES 2>&1 | grep -v -E '^\[(INFO|WARN)\]')
	if [ -n "$out" ]; then
		echo "$out"
		status=1
	else
		echo "ok"
	fi
else
	echo "(no Luau files)"
fi

echo "== selene"
selene "${TARGETS[@]}" || status=1

if [ "${QUIET_FORMAT:-0}" != "1" ]; then
	echo "== stylua --check"
	stylua --check "${TARGETS[@]}" >/dev/null 2>&1 && echo "ok" || { echo "formatting differs (run: stylua <paths>)"; status=1; }
fi

exit $status
