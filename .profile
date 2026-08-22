# PATH Guard login snippet.
# Source this from ~/.profile after the usual environment setup.

PATH_GUARD_HOME="${PATH_GUARD_HOME:-$HOME/.local/share/path-guard}"

if [ -x "$PATH_GUARD_HOME/bin/path-guard.sh" ]; then
  PATH="$("$PATH_GUARD_HOME/bin/path-guard.sh" --dedupe --quiet)"
  export PATH
fi
