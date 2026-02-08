#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
    cat >&2 <<'EOF'
Usage: run.sh [OPTIONS] FILE_OR_DIR

Check markdown files for broken links.

Options:
    --local-only       Skip remote URL checks
    --format text|json Output format (default: text)
    --timeout SECS     HTTP timeout (default: 10)
    -h, --help         Show this help
EOF
    exit "${1:-0}"
}

LOCAL_ONLY=""
FORMAT="text"
TIMEOUT="10"
TARGET=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --local-only) LOCAL_ONLY="--local-only"; shift ;;
        --format) FORMAT="$2"; shift 2 ;;
        --timeout) TIMEOUT="$2"; shift 2 ;;
        -h|--help) usage 0 ;;
        -*) echo "Unknown option: $1" >&2; usage 1 ;;
        *) TARGET="$1"; shift ;;
    esac
done

if [[ -z "$TARGET" ]]; then
    echo "Error: FILE_OR_DIR is required" >&2
    usage 1
fi

if [[ ! -e "$TARGET" ]]; then
    echo "Error: $TARGET does not exist" >&2
    exit 2
fi

exec python3 "$SCRIPT_DIR/check_links.py" --format "$FORMAT" --timeout "$TIMEOUT" $LOCAL_ONLY "$TARGET"
