#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
INSOQ="$ROOT_DIR/bin/insoq"
INSOQ_ENTROPY="$ROOT_DIR/bin/insoq-entropy"

TEST_DIR="$(mktemp -d)"
TEST_FAIL_DIR="$(mktemp -d)"
trap 'rm -rf -- "$TEST_DIR" "$TEST_FAIL_DIR"' EXIT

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

expect_analysis_failure() {
    local name="$1"
    local expected_error="$2"
    local insoq_bin="${3:-$INSOQ}"
    local output="$TEST_DIR/failure-output.txt"

    if PATH="$TEST_FAIL_DIR:$PATH" "$insoq_bin" analyze "$TEST_DIR/sample.txt" > "$output" 2>&1; then
        fail "$name"
    elif grep -Fq "$expected_error" "$output" &&
         ! grep -q 'ANALYSIS COMPLETE' "$output"; then
        pass "$name"
    else
        fail "$name"
    fi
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

# Test 9: Valid BMP structure
python3 -c 'import struct,sys; data=b"BM"+struct.pack("<IHHI",58,0,0,54)+struct.pack("<IiiHHIIiiII",40,1,1,1,24,0,4,2835,2835,0,0)+bytes([0,0,255,0]); open(sys.argv[1],"wb").write(data)' "$TEST_DIR/sample.bmp"
if "$INSOQ" analyze "$TEST_DIR/sample.bmp" 2>/dev/null | grep "BMP image" >/dev/null; then
    pass "Valid BMP structure detection"
else
    fail "Valid BMP structure detection"
fi

# Test 10: Reject false BMP signature
printf 'BM25 results are in\n' > "$TEST_DIR/fake-bmp.txt"
if "$INSOQ" analyze "$TEST_DIR/fake-bmp.txt" 2>/dev/null | grep "Unknown / unrecognized signature" >/dev/null; then
    pass "False BMP signature rejection"
else
    fail "False BMP signature rejection"
fi

# Test 11: Valid PE header
python3 -c 'import struct,sys; data=bytearray(128); data[:2]=b"MZ"; struct.pack_into("<I",data,60,64); data[64:68]=b"PE\0\0"; open(sys.argv[1],"wb").write(data)' "$TEST_DIR/sample.exe"
if "$INSOQ" analyze "$TEST_DIR/sample.exe" 2>/dev/null | grep "Windows PE executable" >/dev/null; then
    pass "Valid PE header detection"
else
    fail "Valid PE header detection"
fi

# Test 12: Reject false MZ signature
printf 'MZ was here\n' > "$TEST_DIR/fake-mz.txt"
if "$INSOQ" analyze "$TEST_DIR/fake-mz.txt" 2>/dev/null | grep "Unknown / unrecognized signature" >/dev/null; then
    pass "False MZ signature rejection"
else
    fail "False MZ signature rejection"
fi

# Test 13: TIFF little-endian signature
printf "\x49\x49\x2a\x00" > "$TEST_DIR/sample-le.tiff"
if "$INSOQ" analyze "$TEST_DIR/sample-le.tiff" 2>/dev/null | grep "TIFF image (little-endian)" >/dev/null; then
    pass "TIFF little-endian signature detection"
else
    fail "TIFF little-endian signature detection"
fi

# Test 14: TIFF big-endian signature
printf "\x4d\x4d\x00\x2a" > "$TEST_DIR/sample-be.tiff"
if "$INSOQ" analyze "$TEST_DIR/sample-be.tiff" 2>/dev/null | grep "TIFF image (big-endian)" >/dev/null; then
    pass "TIFF big-endian signature detection"
else
    fail "TIFF big-endian signature detection"
fi

# Tests 15-32: GZIP structural and integrity validation
python3 - "$TEST_DIR" <<'PYFIXTURES'
import gzip
import sys
from pathlib import Path

directory = Path(sys.argv[1])
valid = gzip.compress(b"INSOQ GZIP regression test")

(directory / "valid.gz").write_bytes(valid)
(directory / "valid-concatenated.gz").write_bytes(
    gzip.compress(b"first member") + gzip.compress(b"second member")
)

# GZIP optional fields: FEXTRA, FNAME, FCOMMENT, and FHCRC.
import struct
import zlib

payload = b"optional header regression"
compressor = zlib.compressobj(wbits=-zlib.MAX_WBITS)
compressed = compressor.compress(payload) + compressor.flush()
header = (
    b"\x1f\x8b\x08\x1e"
    + b"\x00\x00\x00\x00\x00\xff"
    + struct.pack("<H", 3)
    + b"XYZ"
    + b"sample.bin\x00"
    + b"fixture comment\x00"
)
header_crc = zlib.crc32(header) & 0xffff
trailer = struct.pack(
    "<II", zlib.crc32(payload) & 0xffffffff, len(payload)
)
optional_header_gzip = (
    header + struct.pack("<H", header_crc) + compressed + trailer
)
(directory / "optional-header.gz").write_bytes(optional_header_gzip)

bad_header_crc = bytearray(optional_header_gzip)
bad_header_crc[len(header)] ^= 0x01
(directory / "bad-header-crc.gz").write_bytes(bad_header_crc)
(directory / "truncated-optional-header.gz").write_bytes(
    b"\x1f\x8b\x08\x08" + b"\x00" * 6 + b"unfinished-name"
)

bad_crc = bytearray(valid)
bad_crc[-8] ^= 0x01
(directory / "bad-crc.gz").write_bytes(bad_crc)

bad_method = bytearray(valid)
bad_method[2] = 0
(directory / "bad-method.gz").write_bytes(bad_method)

reserved_flags = bytearray(valid)
reserved_flags[3] |= 0x20
(directory / "reserved-flags.gz").write_bytes(reserved_flags)

first_member = gzip.compress(b"first member")
second_member = bytearray(gzip.compress(b"second member"))
second_member[3] |= 0x20
(directory / "invalid-second-member.gz").write_bytes(
    first_member + second_member
)

bad_second_crc = bytearray(gzip.compress(b"second member"))
bad_second_crc[-8] ^= 0x01
(directory / "bad-second-crc.gz").write_bytes(
    first_member + bad_second_crc
)

(directory / "short-header.gz").write_bytes(valid[:8])
(directory / "short-trailer.gz").write_bytes(valid[:-4])
(directory / "highly-compressible.gz").write_bytes(
    gzip.compress(b"A" * (32 * 1024 * 1024))
)
(directory / "padded.gz").write_bytes(valid + b"\x00" * (2 * 1024 * 1024 + 17))
(directory / "trailing-data.gz").write_bytes(valid + b"TRAILING DATA")
(directory / "exact-limit.gz").write_bytes(
    gzip.compress(b"A" * (64 * 1024 * 1024), compresslevel=1)
)
(directory / "over-limit.gz").write_bytes(
    gzip.compress(b"A" * (65 * 1024 * 1024), compresslevel=1)
)
(directory / "combined-over-limit.gz").write_bytes(
    gzip.compress(b"A" * (40 * 1024 * 1024), compresslevel=1)
    + gzip.compress(b"B" * (25 * 1024 * 1024), compresslevel=1)
)
PYFIXTURES

expect_format() {
    local name="$1"
    local fixture="$2"
    local expected="$3"

    if "$INSOQ" analyze "$fixture" 2>/dev/null |
        grep -Fx "  Format: $expected" >/dev/null; then
        pass "$name"
    else
        fail "$name"
    fi
}

expect_format "Valid GZIP integrity detection" "$TEST_DIR/valid.gz" "GZIP archive"
expect_format "Valid concatenated GZIP members detection" "$TEST_DIR/valid-concatenated.gz" "GZIP archive"
expect_format "GZIP optional-header validation" "$TEST_DIR/optional-header.gz" "GZIP archive"
expect_format "Corrupted GZIP optional-header CRC rejection" "$TEST_DIR/bad-header-crc.gz" "Unknown / unrecognized signature"
expect_format "Truncated GZIP optional-header identification" "$TEST_DIR/truncated-optional-header.gz" "GZIP archive (incomplete)"
expect_format "Highly compressible GZIP integrity detection" "$TEST_DIR/highly-compressible.gz" "GZIP archive"
expect_format "Corrupted GZIP CRC rejection" "$TEST_DIR/bad-crc.gz" "Unknown / unrecognized signature"
expect_format "Invalid GZIP method rejection" "$TEST_DIR/bad-method.gz" "Unknown / unrecognized signature"
expect_format "Reserved GZIP flags rejection" "$TEST_DIR/reserved-flags.gz" "Unknown / unrecognized signature"
expect_format "Reserved GZIP flags in later member rejection" "$TEST_DIR/invalid-second-member.gz" "Unknown / unrecognized signature"
expect_format "Corrupted GZIP CRC in later member rejection" "$TEST_DIR/bad-second-crc.gz" "Unknown / unrecognized signature"
expect_format "Truncated GZIP header identification" "$TEST_DIR/short-header.gz" "GZIP archive (incomplete)"
expect_format "Truncated GZIP trailer identification" "$TEST_DIR/short-trailer.gz" "GZIP archive (incomplete)"
expect_format "GZIP zero-padding identification" "$TEST_DIR/padded.gz" "GZIP archive (trailing zero padding)"
expect_format "GZIP trailing-data identification" "$TEST_DIR/trailing-data.gz" "GZIP archive (trailing data)"
expect_format "GZIP exact verification-limit acceptance" "$TEST_DIR/exact-limit.gz" "GZIP archive"
expect_format "GZIP decompression-limit enforcement" "$TEST_DIR/over-limit.gz" "GZIP archive (not fully verified; size limit)"
expect_format "Cumulative GZIP decompression-limit enforcement" "$TEST_DIR/combined-over-limit.gz" "GZIP archive (not fully verified; size limit)"

# Tests 33-40: ICO directory and resource validation
python3 - "$TEST_DIR" <<'PYFIXTURES'
import struct
import sys
from pathlib import Path

directory = Path(sys.argv[1])

def make_ico(reserved=0, image_type=1, count=1,
             entry_reserved=0, image_size=4, image_offset=22,
             payload=b"DATA"):
    header = struct.pack("<HHH", reserved, image_type, count)
    entry = struct.pack(
        "<BBBBHHII",
        16, 16, 0, entry_reserved,
        1, 32, image_size, image_offset
    )
    return header + entry + payload

fixtures = {
    "valid.ico": make_ico(),
    "bad-reserved.ico": make_ico(reserved=1),
    "bad-type.ico": make_ico(image_type=2),
    "zero-count.ico": make_ico(count=0),
    "bad-entry-reserved.ico": make_ico(entry_reserved=1),
    "zero-image-size.ico": make_ico(image_size=0),
    "out-of-bounds.ico": make_ico(image_offset=100),
    "truncated-directory.ico": struct.pack("<HHH", 0, 1, 1) + b"\x10\x10",
}

for name, content in fixtures.items():
    (directory / name).write_bytes(content)
PYFIXTURES

expect_format "Valid ICO directory detection" "$TEST_DIR/valid.ico" "ICO image"
expect_format "Invalid ICO reserved field rejection" "$TEST_DIR/bad-reserved.ico" "Unknown / unrecognized signature"
expect_format "Invalid ICO type rejection" "$TEST_DIR/bad-type.ico" "Unknown / unrecognized signature"
expect_format "Zero ICO image count rejection" "$TEST_DIR/zero-count.ico" "Unknown / unrecognized signature"
expect_format "Invalid ICO entry reserved byte rejection" "$TEST_DIR/bad-entry-reserved.ico" "Unknown / unrecognized signature"
expect_format "Zero ICO image size rejection" "$TEST_DIR/zero-image-size.ico" "Unknown / unrecognized signature"
expect_format "Out-of-bounds ICO resource rejection" "$TEST_DIR/out-of-bounds.ico" "Unknown / unrecognized signature"
expect_format "Truncated ICO directory rejection" "$TEST_DIR/truncated-directory.ico" "Unknown / unrecognized signature"

# Test 32: SQLite signature
printf "SQLite format 3\x00" > "$TEST_DIR/sample.db"
if "$INSOQ" analyze "$TEST_DIR/sample.db" 2>/dev/null | grep "SQLite database" >/dev/null; then
    pass "SQLite signature detection"
else
    fail "SQLite signature detection"
fi

# Test 33: Dangling symbolic-link protection
ln -s "$TEST_DIR/nonexistent" "$TEST_DIR/dangling.txt"

if "$INSOQ" analyze "$TEST_DIR/sample.txt" --save "$TEST_DIR/dangling.txt" >/dev/null 2>&1; then
    fail "Dangling symbolic-link protection"
else
    pass "Dangling symbolic-link protection"
fi

# Test 34: SHA-256 failure handling
cat > "$TEST_FAIL_DIR/sha256sum" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
chmod +x "$TEST_FAIL_DIR/sha256sum"

expect_analysis_failure "SHA-256 failure handling" "SHA-256 calculation failed."

rm -f -- "$TEST_FAIL_DIR/sha256sum"

# Test 35: File identification failure handling
cat > "$TEST_FAIL_DIR/file" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
chmod +x "$TEST_FAIL_DIR/file"

expect_analysis_failure "File identification failure handling" "File identification failed."

rm -f -- "$TEST_FAIL_DIR/file"

# Test 36: Magic-byte inspection failure handling
cat > "$TEST_FAIL_DIR/xxd" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
chmod +x "$TEST_FAIL_DIR/xxd"

expect_analysis_failure "Magic-byte inspection failure handling" "Magic-byte inspection failed."

rm -f -- "$TEST_FAIL_DIR/xxd"

# Test 37: String extraction failure handling
cat > "$TEST_FAIL_DIR/strings" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
chmod +x "$TEST_FAIL_DIR/strings"

expect_analysis_failure "String extraction failure handling" "String extraction failed."

rm -f -- "$TEST_FAIL_DIR/strings"

# Test 38: Hex preview failure handling
cat > "$TEST_FAIL_DIR/xxd" <<'EOF'
#!/usr/bin/env bash
count_file="${BASH_SOURCE[0]}.count"
count=0
[[ -f "$count_file" ]] && read -r count < "$count_file"
count=$((count + 1))
printf '%s\n' "$count" > "$count_file"

if [[ "$count" -eq 1 ]]; then
    printf '7f454c46\n'
    exit 0
fi

exit 1
EOF
chmod +x "$TEST_FAIL_DIR/xxd"

expect_analysis_failure "Hex preview failure handling" "Hex preview generation failed."

rm -f -- "$TEST_FAIL_DIR/xxd" "$TEST_FAIL_DIR/xxd.count"

# Test 39: Entropy analysis failure handling
cp -- "$INSOQ" "$TEST_FAIL_DIR/insoq"

cat > "$TEST_FAIL_DIR/insoq-entropy" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
chmod +x "$TEST_FAIL_DIR/insoq-entropy"

expect_analysis_failure "Entropy analysis failure handling" "Entropy analysis failed." "$TEST_FAIL_DIR/insoq"

rm -f -- "$TEST_FAIL_DIR/insoq" "$TEST_FAIL_DIR/insoq-entropy"

# Test 40: Missing dependency detection
for tool in bash python3 file stat sha256sum xxd mktemp date sed cat ln rm; do
    ln -s "$(command -v "$tool")" "$TEST_FAIL_DIR/$tool"
done

output="$TEST_DIR/missing-dependency-output.txt"

if PATH="$TEST_FAIL_DIR:$ROOT_DIR/bin" insoq analyze "$TEST_DIR/sample.txt" > "$output" 2>&1; then
    fail "Missing dependency detection"
elif grep -Fq "Missing dependency: strings" "$output" &&
     ! grep -q 'ANALYSIS COMPLETE' "$output"; then
    pass "Missing dependency detection"
else
    fail "Missing dependency detection"
fi

rm -f -- "$TEST_FAIL_DIR"/*

# Test 41: Missing Python dependency detection
for tool in bash file stat sha256sum strings xxd mktemp date sed cat ln rm; do
    ln -s "$(command -v "$tool")" "$TEST_FAIL_DIR/$tool"
done

output="$TEST_DIR/missing-python-output.txt"

if PATH="$TEST_FAIL_DIR:$ROOT_DIR/bin" insoq analyze "$TEST_DIR/sample.txt" > "$output" 2>&1; then
    fail "Missing Python dependency detection"
elif grep -Fq "Missing dependency: python3" "$output" &&
     ! grep -q 'ANALYSIS COMPLETE' "$output"; then
    pass "Missing Python dependency detection"
else
    fail "Missing Python dependency detection"
fi

rm -f -- "$TEST_FAIL_DIR"/*

# Test 42: Terminal-safe filename display
python3 -c 'import pathlib,sys; pathlib.Path(sys.argv[1]).write_text("Harmless test content\n")' "$TEST_DIR/"$'my report é-\x1b[31mRED\x07\nforged.txt'

output="$TEST_DIR/filename-utf8-output.bin"

if LC_ALL=C.utf8 "$INSOQ" analyze "$TEST_DIR/"$'my report é-\x1b[31mRED\x07\nforged.txt' > "$output" 2>&1 &&
   python3 -c '
import sys
data = open(sys.argv[1], "rb").read()
expected = "my report é-?[31mRED??forged.txt".encode()
valid = (
    expected in data
    and b"\x1b" not in data
    and b"\x07" not in data
)
sys.exit(0 if valid else 1)
' "$output"; then
    pass "UTF-8 filename sanitization"
else
    fail "UTF-8 filename sanitization"
fi

output="$TEST_DIR/filename-c-output.bin"

if LC_ALL=C "$INSOQ" analyze "$TEST_DIR/"$'my report é-\x1b[31mRED\x07\nforged.txt' > "$output" 2>&1 &&
   python3 -c '
import sys
data = open(sys.argv[1], "rb").read()
expected = b"my report ??-?[31mRED??forged.txt"
valid = (
    expected in data
    and b"\x1b" not in data
    and b"\x07" not in data
)
sys.exit(0 if valid else 1)
' "$output"; then
    pass "C locale filename sanitization"
else
    fail "C locale filename sanitization"
fi
rm -f -- "$TEST_FAIL_DIR"/*

printf '\n  ─────────────────────────────────────\n'
# Test 43: Failed saved report cleanup
cat > "$TEST_FAIL_DIR/strings" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
chmod +x "$TEST_FAIL_DIR/strings"

report="$TEST_DIR/failed-report.txt"
output="$TEST_DIR/failed-save-output.txt"

if PATH="$TEST_FAIL_DIR:$PATH" "$INSOQ" analyze "$TEST_DIR/sample.txt" --save "$report" > "$output" 2>&1; then
    fail "Failed saved report cleanup"
elif [[ ! -e "$report" && ! -L "$report" ]] &&
     ! compgen -G "$TEST_DIR/.insoq-report.*" > /dev/null; then
    pass "Failed saved report cleanup"
else
    fail "Failed saved report cleanup"
fi

rm -f -- "$TEST_FAIL_DIR/strings"

# Test 44: Terminal-safe saved report path
hostile_report="$TEST_DIR/"$'saved report \x1b[31mRED\x07\nforged.analysis.txt'
output="$TEST_DIR/saved-report-output.bin"

if LC_ALL=C.utf8 "$INSOQ" analyze "$TEST_DIR/sample.txt" --save "$hostile_report" > "$output" 2>&1 &&
   [[ -s "$hostile_report" ]] &&
   python3 -c '
import sys
data = open(sys.argv[1], "rb").read()
expected = b"Report saved: " + sys.argv[2].encode()
valid = (
    expected in data
    and b"\x1b" not in data
    and b"\x07" not in data
)
sys.exit(0 if valid else 1)
' "$output" "$TEST_DIR/saved report ?[31mRED??forged.analysis.txt"; then
    pass "Terminal-safe saved report path"
else
    fail "Terminal-safe saved report path"
fi

# Test 45: Terminal-safe unknown command
hostile_command=$'bad\x1b[31mcmd\x07\nforged'
output="$TEST_DIR/unknown-command-output.bin"

if LC_ALL=C.utf8 "$INSOQ" "$hostile_command" > "$output" 2>&1; then
    fail "Terminal-safe unknown command"
elif python3 -c '
import sys
data = open(sys.argv[1], "rb").read()
expected = b"Unknown command: " + sys.argv[2].encode()
valid = (
    expected in data
    and b"\x1b" not in data
    and b"\x07" not in data
)
sys.exit(0 if valid else 1)
' "$output" "bad?[31mcmd??forged"; then
    pass "Terminal-safe unknown command"
else
    fail "Terminal-safe unknown command"
fi

printf '  Passed: %s\n' "$PASS"
printf '  Failed: %s\n' "$FAIL"
printf '  ─────────────────────────────────────\n\n'

if [[ "$FAIL" -gt 0 ]]; then
    exit 1
fi

printf '  ∴ ALL TESTS PASSED\n\n'
