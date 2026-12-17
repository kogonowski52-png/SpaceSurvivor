#!/usr/bin/env bash
set -euo pipefail

if (( $# == 0 )); then
    printf 'Usage: %s command [arguments ...]\n' "$0" >&2
    exit 64
fi

log="$(mktemp "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/galaxy-maven.XXXXXX")"
trap 'rm -f -- "$log"' EXIT

max_attempts=4
delay=15
transient='https://repo\.maven\.apache\.org/.*(received status code|http(/[0-9.]+)?)[[:space:]]+(408|429|500|502|503|504)([^0-9]|$)'

for (( attempt=1; attempt<=max_attempts; attempt++ )); do
    if "$@" 2>&1 | tee "$log"; then
        exit 0
    else
        statuses=("${PIPESTATUS[@]}")
    fi
    if (( statuses[1] != 0 )); then
        exit "${statuses[1]}"
    fi
    if ! grep -Eiq "$transient" "$log"; then
        exit "${statuses[0]}"
    fi
    if (( attempt == max_attempts )); then
        if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
            printf '::error title=Maven Central::Transient HTTP errors persisted after %d attempts.\n' "$max_attempts"
        fi
        exit "${statuses[0]}"
    fi
    printf 'Maven Central request failed temporarily (attempt %d/%d). Retrying in %ds.\n' \
        "$attempt" "$max_attempts" "$delay" >&2
    sleep "$delay"
    delay=$(( delay * 2 ))
done
