# keyaudit-sh

Shell profiles collect exports for years. Key Audit reads those files and
flags variable names that look like credentials before they land in a dotfiles
repo or a shared image.

## What it checks

- `export`, `declare -x`, and bare `NAME=value` assignments.
- Names matched against `high` (tokens, keys) and `medium` (sessions, auth).
- `allow` entries win over both lists, so `TOKENIZER_CACHE` stays quiet.
- Commented lines are skipped, unreadable files are reported and ignored.
- Values are never printed, only their shape: `quoted, 40 chars`.

## Usage

    bin/keyaudit ~/.bashrc ~/.zshrc

    /home/u/.bashrc:12: high GITHUB_TOKEN (quoted, 40 chars)
    /home/u/.zshrc:7: medium SESSION_COOKIE (literal, 24 chars)
    1 high, 1 medium across 2 record(s)

JSON output for pipelines:

    bin/keyaudit --json ~/.bashrc

Patterns live in `config/patterns.json`. Point `--config` at your own copy to
add internal prefixes.

## Caveats

- Name matching only; a secret in `FOO=...` stays invisible.
- No history files, no `.env` parsing, no network lookups.
- Needs bash 4+ for the entry point; the reader is plain awk.

## Tests

    tests/run.sh
