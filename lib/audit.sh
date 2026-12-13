# shellcheck shell=bash
# Name matching and profile scanning. Source after lib/json.sh.

HIGH=()
MEDIUM=()
ALLOW=()
RECORDS=()
HITS_HIGH=0
HITS_MEDIUM=0

audit_load_patterns() {
  local config=$1 name
  while IFS= read -r name; do HIGH+=("$name"); done < <(json_array "$config" high)
  while IFS= read -r name; do MEDIUM+=("$name"); done < <(json_array "$config" medium)
  while IFS= read -r name; do ALLOW+=("$name"); done < <(json_array "$config" allow)
  [ "${#HIGH[@]}" -gt 0 ]
}

audit_allowed() {
  local var=$1 item
  for item in ${ALLOW[@]+"${ALLOW[@]}"}; do
    case "$var" in *"$item"*) return 0 ;; esac
  done
  return 1
}

audit_classify() {
  local var=$1 item
  if audit_allowed "$var"; then
    printf 'none'
    return 0
  fi
  for item in ${HIGH[@]+"${HIGH[@]}"}; do
    case "$var" in *"$item"*) printf 'high'; return 0 ;; esac
  done
  for item in ${MEDIUM[@]+"${MEDIUM[@]}"}; do
    case "$var" in *"$item"*) printf 'medium'; return 0 ;; esac
  done
  printf 'none'
}

audit_var_name() {
  local line=$1 name=""
  if [[ $line =~ ^[[:space:]]*(export|declare[[:space:]]+-x|readonly)[[:space:]]+([A-Za-z_][A-Za-z0-9_]*) ]]; then
    name=${BASH_REMATCH[2]}
  elif [[ $line =~ ^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)= ]]; then
    name=${BASH_REMATCH[1]}
  fi
  [ -n "$name" ] || return 1
  printf '%s' "$name"
}

audit_value_shape() {
  local line=$1 raw
  if [ "${line#*=}" = "$line" ]; then
    printf 'unset'
    return 0
  fi
  raw=${line#*=}
  raw=${raw%"${raw##*[![:space:]]}"}
  case "$raw" in
    "") printf 'empty' ;;
    \"*\"|\'*\') printf 'quoted, %d chars' "$(( ${#raw} - 2 ))" ;;
    *) printf 'literal, %d chars' "${#raw}" ;;
  esac
}

audit_record() {
  local file=$1 lineno=$2 severity=$3 name=$4 shape=$5
  RECORDS+=("${file}|${lineno}|${severity}|${name}|${shape}")
  if [ "$severity" = "high" ]; then
    HITS_HIGH=$((HITS_HIGH + 1))
  else
    HITS_MEDIUM=$((HITS_MEDIUM + 1))
  fi
}

audit_scan_file() {
  local file=$1 line var severity shape lineno=0
  while IFS= read -r line || [ -n "$line" ]; do
    lineno=$((lineno + 1))
    case "$line" in
      \#*) continue ;;
    esac
    var=$(audit_var_name "$line") || continue
    severity=$(audit_classify "$var")
    [ "$severity" = "none" ] && continue
    shape=$(audit_value_shape "$line")
    audit_record "$file" "$lineno" "$severity" "$var" "$shape"
  done < "$file"
}
