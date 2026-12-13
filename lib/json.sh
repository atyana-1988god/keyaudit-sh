# shellcheck shell=bash
# Minimal reader for the flat pattern file. Only string arrays are supported.

json_array() {
  local file=$1 key=$2
  [ -r "$file" ] || return 1
  awk -v key="$key" '
    BEGIN { q = sprintf("%c", 34) }
    {
      line = $0
      if (!inside) {
        if (index(line, q key q) == 0) next
        if (line !~ /\[/) next
        inside = 1
        sub(/^[^[]*\[/, "", line)
      }
      while (match(line, /"[^"]*"/)) {
        print substr(line, RSTART + 1, RLENGTH - 2)
        line = substr(line, RSTART + RLENGTH)
      }
      if (line ~ /\]/) inside = 0
    }
  ' "$file"
}
