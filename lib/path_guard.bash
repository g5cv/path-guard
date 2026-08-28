# shellcheck shell=bash
# PATH helpers shared by the guard entry point and the test runner.

path_guard_trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

path_guard_dedupe() {
  local raw="$1"
  local rest="$raw"
  local entry
  local seen=""
  while [ -n "$rest" ]; do
    if [ "${rest#*:}" = "$rest" ]; then
      entry="$rest"
      rest=""
    else
      entry="${rest%%:*}"
      rest="${rest#*:}"
    fi
    entry="$(path_guard_trim "$entry")"
    if [ -z "$entry" ]; then
      continue
    fi
    case ":${seen}:" in
      *":${entry}:"*) continue ;;
    esac
    if [ -z "$seen" ]; then
      seen="$entry"
    else
      seen="${seen}:${entry}"
    fi
  done
  printf '%s' "$seen"
}

path_guard_duplicates() {
  local raw="$1"
  local rest="$raw"
  local entry
  local seen=""
  local dups=""
  while [ -n "$rest" ]; do
    if [ "${rest#*:}" = "$rest" ]; then
      entry="$rest"
      rest=""
    else
      entry="${rest%%:*}"
      rest="${rest#*:}"
    fi
    entry="$(path_guard_trim "$entry")"
    if [ -z "$entry" ]; then
      continue
    fi
    case ":${seen}:" in
      *":${entry}:"*)
        case ":${dups}:" in
          *":${entry}:"*) : ;;
          *)
            if [ -z "$dups" ]; then
              dups="$entry"
            else
              dups="${dups}:${entry}"
            fi
            ;;
        esac
        ;;
      *)
        if [ -z "$seen" ]; then
          seen="$entry"
        else
          seen="${seen}:${entry}"
        fi
        ;;
    esac
  done
  printf '%s' "$dups"
}

path_guard_missing() {
  local raw="$1"
  local rest="$raw"
  local entry
  local out=""
  while [ -n "$rest" ]; do
    if [ "${rest#*:}" = "$rest" ]; then
      entry="$rest"
      rest=""
    else
      entry="${rest%%:*}"
      rest="${rest#*:}"
    fi
    entry="$(path_guard_trim "$entry")"
    if [ -z "$entry" ]; then
      continue
    fi
    if [ ! -d "$entry" ]; then
      if [ -z "$out" ]; then
        out="$entry"
      else
        out="${out}:${entry}"
      fi
    fi
  done
  printf '%s' "$out"
}

path_guard_count() {
  local raw="$1"
  local rest="$raw"
  local total=0
  if [ -z "$raw" ]; then
    printf '0'
    return 0
  fi
  while [ -n "$rest" ]; do
    total=$((total + 1))
    if [ "${rest#*:}" = "$rest" ]; then
      rest=""
    else
      rest="${rest#*:}"
    fi
  done
  printf '%s' "$total"
}

path_guard_json_escape() {
  local value="$1"
  value="$(printf '%s' "$value" | sed 's/"/\\"/g')"
  printf '%s' "$value"
}

path_guard_json_list() {
  local raw="$1"
  local rest="$raw"
  local entry
  local out=""
  if [ -z "$raw" ]; then
    printf '[]'
    return 0
  fi
  while [ -n "$rest" ]; do
    if [ "${rest#*:}" = "$rest" ]; then
      entry="$rest"
      rest=""
    else
      entry="${rest%%:*}"
      rest="${rest#*:}"
    fi
    if [ -z "$out" ]; then
      out="\"$(path_guard_json_escape "$entry")\""
    else
      out="${out},\"$(path_guard_json_escape "$entry")\""
    fi
  done
  printf '[%s]' "$out"
}
