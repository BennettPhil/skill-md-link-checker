#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT
PASS=0
FAIL=0

check() {
    local desc="$1" expected="$2" actual="$3"
    if [[ "$expected" == "$actual" ]]; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc"
        echo "    expected: $expected"
        echo "    actual:   $actual"
        FAIL=$((FAIL + 1))
    fi
}

check_contains() {
    local desc="$1" needle="$2" haystack="$3"
    if echo "$haystack" | grep -qF -- "$needle"; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (not found: '$needle')"
        FAIL=$((FAIL + 1))
    fi
}

echo "=== md-link-checker tests ==="

# Setup test files
mkdir -p "$TMPDIR/docs"
echo "existing content" > "$TMPDIR/docs/setup.md"

cat > "$TMPDIR/test.md" << 'MDEOF'
# Test Doc

Link to [setup](docs/setup.md) works.
Link to [missing](docs/gone.md) is broken.
Link to [anchor only](#heading) is skipped.
MDEOF

# Test 1: detects broken local link
set +e
output=$(python3 "$SCRIPT_DIR/check_links.py" --local-only --format text "$TMPDIR/test.md" 2>&1)
exit_code=$?
set -e
check "exits 1 for broken link" "1" "$exit_code"
check_contains "reports broken link" "BROKEN" "$output"
check_contains "reports ok link" "OK" "$output"
check_contains "reports docs/gone.md" "docs/gone.md" "$output"

# Test 2: all ok file exits 0
cat > "$TMPDIR/good.md" << 'MDEOF'
[setup](docs/setup.md) is fine.
MDEOF
set +e
python3 "$SCRIPT_DIR/check_links.py" --local-only "$TMPDIR/good.md" >/dev/null 2>&1
exit_code=$?
set -e
check "exits 0 when all ok" "0" "$exit_code"

# Test 3: JSON output
json_output=$(python3 "$SCRIPT_DIR/check_links.py" --local-only --format json "$TMPDIR/test.md" 2>/dev/null || true)
broken_count=$(echo "$json_output" | python3 -c "import json,sys; print(json.load(sys.stdin)['summary']['broken'])")
check "json: broken count" "1" "$broken_count"

# Test 4: directory scanning
output_dir=$(python3 "$SCRIPT_DIR/check_links.py" --local-only "$TMPDIR" 2>/dev/null || true)
check_contains "scans directory" "Summary:" "$output_dir"

# Test 5: --help exits 0
bash "$SCRIPT_DIR/run.sh" --help >/dev/null 2>&1 && code=0 || code=$?
check "--help exits 0" "0" "$code"

# Test 6: --local-only skips remote
cat > "$TMPDIR/remote.md" << 'MDEOF'
[example](https://example.com) is remote.
MDEOF
output_skip=$(python3 "$SCRIPT_DIR/check_links.py" --local-only "$TMPDIR/remote.md" 2>/dev/null)
check_contains "local-only skips remote" "SKIP" "$output_skip"

echo ""
echo "$PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
