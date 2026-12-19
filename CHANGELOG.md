# Changelog

All notable changes to INSOQ will be documented here.

## [Unreleased]

### Planned
- Structured analysis summaries.
- Further input validation and error handling.

## [1.2.5] - 2026-12-19

### Improved
- Bounded GZIP decompression verification to 64 MiB to limit resource exhaustion.
- Distinguished incomplete GZIP streams, trailing zero padding, and nonzero trailing data.
- Preserved integrity verification across concatenated GZIP members, including CRC32 and ISIZE checks.
- Expanded regression coverage for optional GZIP headers, corrupted members, truncation, and cumulative decompression limits.

## [1.2.4] - 2026-12-19

### Improved
- Structural and integrity validation for GZIP streams, including concatenated members.
- Structural validation for ICO directories and image-resource boundaries.

## [1.2.3] - 2026-12-12

### Fixed
- Corrected the placement of planned changes under the Unreleased section.
- Sanitized unknown command output to prevent terminal control-character injection.
- Added regression coverage for hostile unknown command input.

## [1.2.2] - 2026-12-12

### Fixed
- Sanitized report paths in the terminal success message to prevent control-character injection.
- Added regression coverage for escape sequences and newlines in saved report paths.

## [1.2.1] - 2026-12-12

### Improved
- Structural validation for BMP and Windows PE signatures to reduce false-positive detection.
- Terminal-safe filename display and file-identification output.
- Centralized toolkit version definition.
- Documented atomic report generation and added failure-path coverage for report and temporary-file cleanup.

## [1.2.0] - 2026-12-11

### Added
- BMP, TIFF, ICO, and SQLite file-signature recognition.

### Improved
- Memory-efficient Shannon entropy calculation using 1 MB chunks.
- Automated test coverage, expanded from 8 to 14 tests.
- CLI help documentation for file analysis and report generation.

## [1.1.0] - Development release

### Added
- File identification and magic-byte inspection.
- File size and SHA-256 reporting.
- Readable string extraction.
- Hexadecimal preview.
- Shannon entropy analysis.
- Optional text report generation.
- Analysis metadata and safety disclaimer.
