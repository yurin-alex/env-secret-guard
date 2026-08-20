#!/usr/bin/env bash
# Shared pattern definitions and scanning helpers for the staged secret guard.

ENVGUARD_PATTERNS=(
  'aws_access_key_id[[:space:]]*[:=][[:space:]]*AKIA[0-9A-Z]{16}'
  'aws_secret_access_key[[:space:]]*[:=][[:space:]]*[A-Za-z0-9/+=]{40}'
  'github_token[[:space:]]*[:=][[:space:]]*ghp_[A-Za-z0-9]{36}'
  'slack_token[[:space:]]*[:=][[:space:]]*xox[baprs]-[A-Za-z0-9-]{10,}'
  'private_key[[:space:]]*[:=][[:space:]]*-----BEGIN [A-Z ]*PRIVATE KEY-----'
  'password[[:space:]]*[:=][[:space:]]*[^[:space:]]{8,}'
)

ENVGUARD_ALLOW=()

envguard_load_allowlist() {
  local file="$1"
  local line
  if [[ ! -f "$file" ]]; then
    return 0
  fi
  while IFS= read -r line; do
    case "$line" in
      ''|'#'*) continue ;;
    esac
    ENVGUARD_ALLOW+=("$line")
  done < "$file"
}

envguard_is_allowed() {
  local text="$1"
  local rule
  for rule in "${ENVGUARD_ALLOW[@]}"; do
    if [[ "$text" =~ $rule ]]; then
      return 0
    fi
  done
  return 1
}

envguard_match_line() {
  local text="$1"
  local pattern
  for pattern in "${ENVGUARD_PATTERNS[@]}"; do
    if [[ "$text" =~ $pattern ]]; then
      printf '%s\n' "$pattern"
      return 0
    fi
  done
  return 1
}

envguard_scan_file() {
  local path="$1"
  local added
  local line
  local found=1
  local reported=1
  while IFS= read -r added; do
    case "$added" in
      +++*) continue ;;
      +*) line="${added#+}" ;;
      *) continue ;;
    esac
    if envguard_is_allowed "$line"; then
      continue
    fi
    if envguard_match_line "$line" >/dev/null; then
      if [[ "$reported" -eq 1 ]]; then
        printf '%s\n' "$path"
        reported=0
      fi
      printf '  %s\n' "$line"
      found=0
    fi
  done
  return "$found"
}
