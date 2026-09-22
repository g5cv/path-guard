# path-guard

Small shell guard that removes duplicate PATH entries and reports directories
that no longer exist. It never edits your profile on its own: you source a
snippet and decide what runs at login.

```
$ ./bin/path-guard.sh --check --json
{"path":"/usr/local/bin:/usr/bin:/bin:/opt/missing/bin","duplicates":["/usr/local/bin"],"missing":["/opt/missing/bin"],"count":4}
```

## How it works

The guard splits `PATH` on `:`, trims each entry, and keeps the first
occurrence of every directory. Missing directories are reported but never
removed, because a later step in your profile may create them. Settings come
from a small TOML file; nothing is downloaded and no state is written to disk.

## Usage

| Flag | Effect |
| --- | --- |
| `--dedupe` | print the cleaned PATH |
| `--check` | report duplicates and missing directories |
| `--json` | emit the report as one JSON object |
| `--quiet` | print only the cleaned PATH |
| `--config FILE` | read settings from FILE |

Exit codes: `0` clean, `1` duplicates or missing directories found, `2` bad
arguments or an unsupported separator.

Typical login snippet:

```
PATH="$("$HOME/.local/share/path-guard/bin/path-guard.sh" --dedupe --quiet)"
export PATH
```

## Configuration

```toml
# config/path-guard.toml
report_missing = true
separator = ":"
status_on_findings = true
```

`report_missing` turns the missing-directory pass on or off.
`status_on_findings` controls whether findings produce exit code 1, which is
useful in a login hook. `separator` must stay `:` on POSIX systems.

## Output format

Text mode prints one aligned line per finding:

```
$ ./bin/path-guard.sh --check
duplicate:  /usr/local/bin
missing:    /opt/missing/bin
```

JSON mode prints the keys `path`, `duplicates`, `missing`, and `count`, where
`count` is the number of entries after deduplication.

## Project layout

- `bin/path-guard.sh` entry point and flag parsing
- `lib/path_guard.bash` split, trim, dedupe, and missing checks
- `config/path-guard.toml` defaults
- `tests/run_tests.sh` shell assertions and fixture data
- `.profile` snippet to source at login

## Development and tests

```
bash -n bin/path-guard.sh lib/path_guard.bash tests/run_tests.sh
shellcheck -S error bin/path-guard.sh lib/path_guard.bash tests/run_tests.sh
tests/run_tests.sh
```

## Limitations

Entry order is preserved only for the first occurrence. The guard reads `PATH`
only, not `CDPATH` or `MANPATH`, and it does not write to any configuration
file.
