# INSOQ

**Explore. Inspect. Understand.**

A lightweight command-line toolkit for file inspection and basic binary analysis, built with Bash and Python.

INSOQ brings essential file-analysis operations together in a simple terminal interface, helping users inspect file properties, examine binary data, and understand basic file characteristics.

> **Project status: Experimental**
>
> INSOQ is under active development. Features, output formats, and interfaces may change.

---

## Features

- **File identification** — identify file types using the system `file` utility.
- **Magic-byte inspection** — recognize signatures for PNG, JPEG, GIF, PDF, ZIP, GZIP, ELF, Windows executables, 7-Zip, RAR, BMP, TIFF, ICO, and SQLite.
- **File metadata** — display file size, analysis timestamp, and SHA-256 hash.
- **String extraction** — extract readable strings from files.
- **Hexadecimal preview** — inspect the first 128 bytes of a file.
- **Entropy analysis** — calculate Shannon entropy in bits per byte using memory-efficient 1 MB chunked reading.
- **Report generation** — save analysis output to a text report without overwriting an existing destination. Without a custom path, the report is saved as `./FILENAME.analysis.txt` in the current directory.

---

## Requirements

INSOQ is primarily developed and tested on Linux and WSL2 running Ubuntu.

Required tools:

| Dependency | Purpose |
|---|---|
| Bash | Run the command-line interface |
| Python 3 | Entropy calculations and analysis support |
| `file` | File type identification |
| `coreutils` | File metadata and utility operations |
| `binutils` | Readable string extraction |
| `xxd` | Hexadecimal preview |

The `coreutils` dependency includes `stat`, `sha256sum`, `mktemp`, and `ln`.

---

## Installation

### 1. Clone the repository

```bash
git clone https://github.com/HitanshuGedam/insoq.git
cd insoq
```

### 2. Choose how to run INSOQ

**Option A — Run without installing**

You can use INSOQ directly from the cloned repository:

```bash
./bin/insoq help
```

This requires no installation or PATH configuration.

**Option B — Install for your current user**

Install the commands into `~/.local/bin`:

```bash
mkdir -p ~/.local/bin

install -m 755 bin/insoq ~/.local/bin/insoq
install -m 755 bin/insoq-entropy ~/.local/bin/insoq-entropy
install -m 755 bin/insoq-help ~/.local/bin/insoq-help
```

Ensure `~/.local/bin` is included in your `PATH`.

After installation, you can run INSOQ from any directory:

```bash
insoq help
```

---

## Usage

The following examples assume INSOQ has been installed.

### Display available commands

```bash
insoq help
```

### Inspect a file

```bash
insoq analyze sample.bin
```

### Save an analysis report

```bash
insoq analyze sample.bin --save
```

### Choose a report destination

```bash
insoq analyze sample.bin --save reports/sample-report.txt
```

### Calculate entropy independently

```bash
insoq-entropy sample.bin
```

### Display version information

```bash
insoq version
```

### Display project information

```bash
insoq about
```

### Running without installation

If you chose not to install INSOQ, use the repository paths instead:

```bash
./bin/insoq help
./bin/insoq analyze sample.bin
./bin/insoq-entropy sample.bin
```

---

## Project Structure

```text
insoq/
├── bin/
│   ├── insoq
│   ├── insoq-entropy
│   └── insoq-help
├── tests/
│   └── test-insoq.sh
├── README.md
├── CHANGELOG.md
├── LICENSE
└── .gitignore
```

---

## Understanding Entropy

INSOQ uses Shannon entropy to measure the distribution of byte values within a file.

Its theoretical range is **0–8 bits per byte**.

| Entropy | General interpretation |
|---|---|
| Near 0 | Highly repetitive byte distribution |
| Intermediate | More varied byte distribution |
| Near 8 | Relatively uniform byte distribution |

High entropy does not prove that a file is encrypted, packed, or malicious.

Compression, encryption, and legitimate file formats can all produce high entropy. Entropy should therefore be treated as an analytical indicator rather than a definitive classification.

---

## Important Limitations

INSOQ is an educational file-inspection toolkit, not a malware detection engine.

- File signatures are indicators, not proof of file authenticity.
- File identification utilities can make heuristic guesses.
- Entropy alone cannot establish whether a file is malicious.
- Extracted strings and hexadecimal previews provide limited visibility into file contents.
- The tool does not execute, emulate, or sandbox analyzed files.

**Never treat an INSOQ analysis report as proof that a file is safe.**

---

## Tests

Run the automated test suite from the repository root:

```bash
./tests/test-insoq.sh
```

The test suite creates temporary benign files and checks:

- Repeated-byte, uniform-byte, empty-file, and chunk-boundary entropy calculations.
- File analysis and report generation.
- Existing report protection and invalid argument handling.
- BMP, TIFF, ICO, and SQLite signature recognition.
- Symbolic-link edge cases.

No external test framework is required.

---

## Development

INSOQ is being developed incrementally, with an emphasis on:

- Practical Linux tooling.
- File formats and magic-byte signatures.
- Binary inspection fundamentals.
- Entropy analysis.
- Reliable command-line behavior.
- Test coverage and safe report handling.

Contributions, bug reports, and suggestions are welcome.

---

## License

INSOQ is distributed under the [MIT License](LICENSE).

---

**INSOQ**

*Explore. Inspect. Understand.*

Lightweight File Intelligence · ∴ INSPECT
