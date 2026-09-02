#!/usr/bin/env bash
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/path_guard.bash
. "$here/../lib/path_guard.bash"

mode="report"
format="text"
quiet=0
config="$here/../config/path-guard.toml"

usage() {
  cat <<'EOF'
path-guard: deduplicate PATH entries and report missing directories

usage: path-guard.sh [--dedupe] [--check] [--json] [--quiet] [--config FILE]

  --dedupe       print the cleaned PATH instead of a report
  --check        report duplicates and missing directories
  --json         emit the report as a single JSON object
  --quiet        print only the cleaned PATH
  --config FILE  load settings from FILE (default: config/path-guard.toml)
EOF
}

config_get() {
  local key="$1"
  local file="$2"
  if [ ! -r "$file" ]; then
    return 0
  fi
  sed -n "s/^[[:space:]]*${key}[[:space:]]*=[[:space:]]*//p" "$file" \
    | head -n 1 \
    | sed 's/[[:space:]]*$//' \
    | tr -d '"'
}

print_findings() {
  local label="$1"
  local rest="$2"
  local entry
  while [ -n "$rest" ]; do
    if [ "${rest#*:}" = "$rest" ]; then
      entry="$rest"
      rest=""
    else
      entry="${rest%%:*}"
      rest="${rest#*:}"
    fi
    printf '%-11s %s\n' "$label" "$entry"
  done
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dedupe) mode="dedupe" ;;
    --check) mode="check" ;;
    --json) format="json" ;;
    --quiet) quiet=1 ;;
    --config)
      if [ "$#" -lt 2 ]; then
        printf 'path-guard: --config needs a file\n' >&2
        exit 2
      fi
      config="$2"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'path-guard: unknown option %s\n' "$1" >&2
      exit 2
      ;;
  esac
  shift
done

report_missing="$(config_get report_missing "$config")"
if [ -z "$report_missing" ]; then
  report_missing="true"
fi
status_on_findings="$(config_get status_on_findings "$config")"
if [ -z "$status_on_findings" ]; then
  status_on_findings="true"
fi
separator="$(config_get separator "$config")"
if [ -z "$separator" ]; then
  separator=":"
fi
if [ "$separator" != ":" ]; then
  printf 'path-guard: unsupported separator %s\n' "$separator" >&2
  exit 2
fi

raw="${PATH:-}"
cleaned="$(path_guard_dedupe "$raw")"
dups="$(path_guard_duplicates "$raw")"
missing=""
if [ "$report_missing" = "true" ]; then
  missing="$(path_guard_missing "$raw")"
fi

if [ "$quiet" -eq 1 ] || [ "$mode" = "dedupe" ]; then
  printf '%s\n' "$cleaned"
  exit 0
fi

if [ "$format" = "json" ]; then
  printf '{"path":"%s","duplicates":%s,"missing":%s,"count":%s}\n' \
    "$(path_guard_json_escape "$cleaned")" \
    "$(path_guard_json_list "$dups")" \
    "$(path_guard_json_list "$missing")" \
    "$(path_guard_count "$cleaned")"
else
  if [ -z "$dups" ] && [ -z "$missing" ]; then
    printf 'clean: %s entries\n' "$(path_guard_count "$cleaned")"
  fi
  print_findings "duplicate:" "$dups"
  print_findings "missing:" "$missing"
fi

if [ "$status_on_findings" = "true" ] && { [ -n "$dups" ] || [ -n "$missing" ]; }; then
  exit 1
fi
exit 0
