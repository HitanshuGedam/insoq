# INSOQ

**Explore. Inspect. Understand.**

A lightweight command-line toolkit for file inspection and basic binary analysis, built with Bash and Python.

INSOQ brings several useful file-analysis operations together in a simple terminal interface.

> **Project status: Experimental**
>
> This project is under active development. Features, output formats, and interfaces may change.

## Features

- **File identification** — identify file types using the system `file` utility.
- **Magic-byte inspection** — compare file signatures against a small collection of known formats.
- **File metadata** — display file size, analysis timestamp, and SHA-256 hash.
- **String extraction** — extract readable strings from files.
- **Hexadecimal preview** — inspect the first 128 bytes.
- **Entropy analysis** — calculate Shannon entropy in bits per byte.
- **Report generation** — save analysis output to a text report without overwriting an existing destination.

## Requirements

- Linux or WSL2 running Ubuntu (primary development environment).
- Bash
- Python 3
- `file`
- `coreutils` (`stat`, `sha256sum`, `mktemp`, `ln`)
- `binutils` (`strings`)
- `xxd`

## Installation

Clone the repository:

```bash
git clone YOUR_REPOSITORY_URL
cd insoq
```

Replace `YOUR_REPOSITORY_URL` with your actual GitHub repository URL.

Run directly without installing:

```bash
./bin/insoq help
```

From the root of the cloned repository, install the commands for your current user:

```bash
mkdir -p ~/.local/bin
install -m 755 bin/insoq ~/.local/bin/insoq
install -m 755 bin/insoq-entropy ~/.local/bin/insoq-entropy
install -m 755 bin/insoq-help ~/.local/bin/insoq-help
```

Ensure `~/.local/bin` is in your `PATH`.

Then run `insoq help`.

## Project structure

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

## Usage

Run the toolkit directly from its repository:

```bash
./bin/insoq
```

Display available commands:

```bash
./bin/insoq help
```

Inspect a file:

```bash
./bin/insoq analyze sample.bin
```

Save an analysis report:

```bash
./bin/insoq analyze sample.bin --save
```

Choose a report destination:

```bash
./bin/insoq analyze sample.bin --save reports/sample-report.txt
```

Calculate entropy independently:

```bash
./bin/insoq-entropy sample.bin
```

Display version and project information:

```bash
./bin/insoq version
./bin/insoq about
```

## Understanding entropy

Shannon entropy measures the distribution of byte values in a file.

Its theoretical range is 0–8 bits per byte:

- Values near 0 indicate a highly repetitive byte distribution.
- Higher values indicate a more varied byte distribution.
- Values near 8 indicate a relatively uniform byte distribution.

High entropy does not prove that a file is encrypted, packed, or malicious. Compression, encryption, and legitimate file formats can all produce high entropy.

## Important limitations

INSOQ is an educational file-inspection toolkit, not a malware detection engine.

- File signatures are indicators, not proof of file authenticity.
- File identification utilities can make heuristic guesses.
- Entropy alone cannot establish whether a file is malicious.
- Extracted strings and hexadecimal previews provide limited visibility into file contents.
- The tool does not execute, emulate, or sandbox analyzed files.

**Never treat an analysis report as proof that a file is safe.**

## Development

The project is being developed incrementally, with an emphasis on practical Linux tooling, file formats, binary inspection, and reliable command-line behavior.

Contributions, bug reports, and suggestions are welcome.

## Tests

Run the automated test suite from the repository root:

```bash
./tests/test-insoq.sh
```

The test suite creates temporary benign files and checks entropy calculations, file analysis, report generation, argument validation, and report overwrite protection.

No external test framework is required.

## License

See [LICENSE](LICENSE) for license information.
