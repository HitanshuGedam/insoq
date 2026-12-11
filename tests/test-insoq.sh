#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
INSOQ="$ROOT_DIR/bin/insoq"
INSOQ_ENTROPY="$ROOT_DIR/bin/insoq-entropy"

TEST_DIR="$(mktemp -d)"
trap 'rm -rf -- "$TEST_DIR"' EXIT

PASS=0
FAIL=0

pass() {
    printf '  [PASS] %s\n' "$1"
    ((PASS += 1))
}

fail() {
    printf '  [FAIL] %s\n' "$1"
    ((FAIL += 1))
}

printf '\n  INSOQ :: TEST SUITE\n'
printf '  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n\n'

# Test 1: Repeated-byte entropy
python3 -c "open('$TEST_DIR/repeated.bin', 'wb').write(b'A' * 4096)"

if "$INSOQ_ENTROPY" "$TEST_DIR/repeated.bin" | grep -q '0.0000 bits/byte'; then
    pass "Repeated-byte entropy"
else
    fail "Repeated-byte entropy"
fi

# Test 2: Uniform-byte entropy
python3 -c "open('$TEST_DIR/uniform.bin', 'wb').write(bytes(range(256)) * 16)"

if "$INSOQ_ENTROPY" "$TEST_DIR/uniform.bin" | grep -q '8.0000 bits/byte'; then
    pass "Uniform-byte entropy"
else
    fail "Uniform-byte entropy"
fi

# Test 3: Empty-file entropy
: > "$TEST_DIR/empty.bin"

if "$INSOQ_ENTROPY" "$TEST_DIR/empty.bin" | grep -q '0.0000 bits/byte'; then
    pass "Empty-file entropy"
else
    fail "Empty-file entropy"
fi


# Test 4: Entropy across chunk boundaries
python3 -c "from pathlib import Path; Path('$TEST_DIR/boundary.bin').write_bytes(b'A' * 1048576 + b'B' * 1048576)"

if "$INSOQ_ENTROPY" "$TEST_DIR/boundary.bin" | grep '1.0000 bits/byte' >/dev/null; then
    pass "Chunk-boundary entropy"
else
    fail "Chunk-boundary entropy"
fi


# Test 5: Basic file analysis
printf 'INSOQ test file\nBinary analysis practice.\n' > "$TEST_DIR/sample.txt"

if "$INSOQ" analyze "$TEST_DIR/sample.txt" > "$TEST_DIR/analysis.txt" &&
   grep -q 'FILE ANALYSIS' "$TEST_DIR/analysis.txt" &&
   grep -q 'SHA-256' "$TEST_DIR/analysis.txt" &&
   grep -q 'ENTROPY ANALYSIS' "$TEST_DIR/analysis.txt"; then
    pass "Basic file analysis"
else
    fail "Basic file analysis"
fi

# Test 6: Report generation
if "$INSOQ" analyze "$TEST_DIR/sample.txt" --save "$TEST_DIR/report.txt" >/dev/null &&
   [[ -s "$TEST_DIR/report.txt" ]] &&
   grep -q 'ANALYSIS REPORT' "$TEST_DIR/report.txt"; then
    pass "Report generation"
else
    fail "Report generation"
fi

# Test 7: Existing report protection
if "$INSOQ" analyze "$TEST_DIR/sample.txt" --save "$TEST_DIR/report.txt" >/dev/null 2>&1; then
    fail "Existing report protection"
else
    pass "Existing report protection"
fi

# Test 8: Invalid extra arguments
if "$INSOQ" analyze "$TEST_DIR/sample.txt" --save "$TEST_DIR/extra.txt" extra >/dev/null 2>&1; then
    fail "Invalid argument rejection"
else
    pass "Invalid argument rejection"
fi

# Test 9: BMP signature
printf "\x42\x4d" > "$TEST_DIR/sample.bmp"
if "$INSOQ" analyze "$TEST_DIR/sample.bmp" 2>/dev/null | grep "BMP image" >/dev/null; then
    pass "BMP signature detection"
else
    fail "BMP signature detection"
fi

# Test 10: TIFF little-endian signature
printf "\x49\x49\x2a\x00" > "$TEST_DIR/sample-le.tiff"
if "$INSOQ" analyze "$TEST_DIR/sample-le.tiff" 2>/dev/null | grep "TIFF image (little-endian)" >/dev/null; then
    pass "TIFF little-endian signature detection"
else
    fail "TIFF little-endian signature detection"
fi

# Test 11: TIFF big-endian signature
printf "\x4d\x4d\x00\x2a" > "$TEST_DIR/sample-be.tiff"
if "$INSOQ" analyze "$TEST_DIR/sample-be.tiff" 2>/dev/null | grep "TIFF image (big-endian)" >/dev/null; then
    pass "TIFF big-endian signature detection"
else
    fail "TIFF big-endian signature detection"
fi

# Test 12: ICO signature
printf "\x00\x00\x01\x00" > "$TEST_DIR/sample.ico"
if "$INSOQ" analyze "$TEST_DIR/sample.ico" 2>/dev/null | grep "ICO image" >/dev/null; then
    pass "ICO signature detection"
else
    fail "ICO signature detection"
fi

# Test 13: SQLite signature
printf "SQLite format 3\x00" > "$TEST_DIR/sample.db"
if "$INSOQ" analyze "$TEST_DIR/sample.db" 2>/dev/null | grep "SQLite database" >/dev/null; then
    pass "SQLite signature detection"
else
    fail "SQLite signature detection"
fi

# Test 14: Dangling symbolic-link protection
ln -s "$TEST_DIR/nonexistent" "$TEST_DIR/dangling.txt"

if "$INSOQ" analyze "$TEST_DIR/sample.txt" --save "$TEST_DIR/dangling.txt" >/dev/null 2>&1; then
    fail "Dangling symbolic-link protection"
else
    pass "Dangling symbolic-link protection"
fi

printf '\n  ─────────────────────────────────────\n'
printf '  Passed: %s\n' "$PASS"
printf '  Failed: %s\n' "$FAIL"
printf '  ─────────────────────────────────────\n\n'

if [[ "$FAIL" -gt 0 ]]; then
    exit 1
fi

printf '  ∴ ALL TESTS PASSED\n\n'
