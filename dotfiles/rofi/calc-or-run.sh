#!/usr/bin/env bash

query="$*"

if [[ "$query" == ">"* ]]; then
    expr="${query#>}"
    expr="${expr#"${expr%%[![:space:]]*}"}"

    if [[ -z "$expr" ]]; then
        echo "Type an expression after > (e.g. > 15% of 84 or > 255 to hex)"
        exit 0
    fi

    result=$(qalc -t "$expr" 2>&1)
    echo "$result"

    if [[ -n "${ROFI_RETV:-}" && "${ROFI_RETV}" -eq 1 ]]; then
        printf '%s' "$result" | wl-copy
        exit 0
    fi
else
    if [[ -n "$query" && -n "${ROFI_RETV:-}" && "${ROFI_RETV}" -eq 1 ]]; then
        setsid -f sh -c "$query" >/dev/null 2>&1
        exit 0
    fi
fi
