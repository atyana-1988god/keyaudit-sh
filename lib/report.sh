# shellcheck shell=bash
# Output formatting for text and JSON modes.

report_emit() {
  local json=$1 quiet=$2
  if [ "$json" -eq 1 ]; then
    report_json
  else
    report_text "$quiet"
  fi
}

report_text() {
  local quiet=$1 rec file lineno severity name shape
  for rec in ${RECORDS[@]+"${RECORDS[@]}"}; do
    IFS='|' read -r file lineno severity name shape <<< "$rec"
    printf '%s:%s: %s %s (%s)\n' "$file" "$lineno" "$severity" "$name" "$shape"
  done
  [ "$quiet" -eq 1 ] && return 0
  printf '%d high, %d medium across %d record(s)\n' \
    "$HITS_HIGH" "$HITS_MEDIUM" "${#RECORDS[@]}"
}

report_json() {
  local rec file lineno severity name shape first=1
  printf '{"version":1,"findings":['
  for rec in ${RECORDS[@]+"${RECORDS[@]}"}; do
    IFS='|' read -r file lineno severity name shape <<< "$rec"
    [ "$first" -eq 1 ] || printf ','
    first=0
    printf '{"file":"%s","line":%d,"severity":"%s","name":"%s","value":"%s"}' \
      "$(report_escape "$file")" "$lineno" "$severity" "$name" "$(report_escape "$shape")"
  done
  printf '],"summary":{"high":%d,"medium":%d,"total":%d}}\n' \
    "$HITS_HIGH" "$HITS_MEDIUM" "${#RECORDS[@]}"
}

report_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

report_status() {
  local strict=$1
  if [ "$strict" -eq 1 ] && [ "$HITS_HIGH" -gt 0 ]; then
    return 1
  fi
  return 0
}
