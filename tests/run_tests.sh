#!/usr/bin/env bash
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/path_guard.bash
. "$here/../lib/path_guard.bash"

failures=0

assert_eq() {
  local label="$1"
  local expected="$2"
  local actual="$3"
  if [ "$expected" = "$actual" ]; then
    printf 'ok   %s\n' "$label"
  else
    printf 'FAIL %s\n' "$label"
    printf '     expected: %s\n' "$expected"
    printf '     actual:   %s\n' "$actual"
    failures=$((failures + 1))
  fi
}

fixture="$here/fixtures/paths.json"
sample="$(sed -n 's/.*"sample_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$fixture")"
expected_clean="$(sed -n 's/.*"expected_clean"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$fixture")"

assert_eq "fixture loads" "/usr/local/bin:/usr/bin:/bin:/usr/local/bin:/opt/missing/bin" "$sample"
assert_eq "dedupe keeps first occurrence" "$expected_clean" "$(path_guard_dedupe "$sample")"
assert_eq "duplicates are listed once" "/usr/local/bin" "$(path_guard_duplicates "$sample")"
assert_eq "empty segments are dropped" "/bin:/usr/bin" "$(path_guard_dedupe ":/bin::/usr/bin:")"
assert_eq "whitespace is trimmed" "/bin:/usr/bin" "$(path_guard_dedupe " /bin : /usr/bin ")"
assert_eq "entry count" "3" "$(path_guard_count "/a:/b:/c")"
assert_eq "json list of one entry" '["/a"]' "$(path_guard_json_list "/a")"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/present"
assert_eq "existing directory is kept quiet" "" "$(path_guard_missing "$work/present")"
assert_eq "absent directory is reported" "$work/gone" "$(path_guard_missing "$work/gone")"

if [ "$failures" -eq 0 ]; then
  printf 'all checks passed\n'
  exit 0
fi
printf '%s check(s) failed\n' "$failures"
exit 1
