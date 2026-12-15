#!/usr/bin/env bash
set -u

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
bin="$root/bin/keyaudit"
config="$root/config/patterns.json"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

pass=0
fail=0

check() {
  local label=$1 want=$2 got=$3
  if [ "$want" = "$got" ]; then
    pass=$((pass + 1))
    printf 'ok   %s\n' "$label"
  else
    fail=$((fail + 1))
    printf 'FAIL %s (want %s, got %s)\n' "$label" "$want" "$got"
  fi
}

cat > "$tmp/profile" <<'FIXTURE'
export PATH="$HOME/bin:$PATH"
export GITHUB_TOKEN="abc123"
export AWS_SECRET_ACCESS_KEY=deadbeef
export SESSION_COOKIE=xyz
export TOKENIZER_CACHE=/tmp/tok
# export API_KEY=commented
FIXTURE

cat > "$tmp/clean" <<'FIXTURE'
export PATH="$HOME/bin:$PATH"
export EDITOR=vim
FIXTURE

out=$("$bin" -c "$config" -q "$tmp/profile")
status=$?
check "text run exits clean" 0 "$status"
check "findings listed" 3 "$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
check "summary counts" "2 high, 1 medium across 3 record(s)" \
  "$("$bin" -c "$config" "$tmp/profile" | tail -n 1)"

json=$("$bin" -c "$config" -j "$tmp/profile")
case "$json" in
  *'"high":2'*) check "json summary high" ok ok ;;
  *) check "json summary high" ok missing ;;
esac

"$bin" -c "$config" -s -q "$tmp/profile" >/dev/null
check "strict exits one" 1 "$?"

check "clean profile" "0 high, 0 medium across 0 record(s)" \
  "$("$bin" -c "$config" "$tmp/clean" | tail -n 1)"

"$bin" --nope >/dev/null 2>&1
check "unknown option exits two" 2 "$?"

printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
