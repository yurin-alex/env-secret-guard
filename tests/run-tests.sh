#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

passed=0
failed=0

report() {
  local name="$1" expected="$2" actual="$3"
  if [[ "$expected" == "$actual" ]]; then
    printf 'ok %s\n' "$name"
    passed=$((passed + 1))
  else
    printf 'not ok %s (expected %s, got %s)\n' "$name" "$expected" "$actual"
    failed=$((failed + 1))
  fi
}

new_repo() {
  local dir="$1"
  mkdir -p "$dir/lib" "$dir/hooks"
  cp "$ROOT/lib/scan.sh" "$dir/lib/scan.sh"
  cp "$ROOT/hooks/pre-commit" "$dir/hooks/pre-commit"
  cp "$ROOT/.envguard-allow" "$dir/.envguard-allow"
  chmod +x "$dir/hooks/pre-commit"
  git -C "$dir" init -q
  git -C "$dir" config user.name "Guard Test"
  git -C "$dir" config user.email "guard@localhost"
  git -C "$dir" add -A
  git -C "$dir" commit -q -m "scaffold"
  git -C "$dir" config core.hooksPath hooks
}

commit_result() {
  local dir="$1"
  if git -C "$dir" commit -q -m "probe" >/dev/null 2>&1; then
    printf 'allowed'
  else
    printf 'blocked'
  fi
}

test_blocks_aws_key() {
  local dir="$WORK/aws"
  new_repo "$dir"
  printf 'aws_access_key_id = AKIAABCDEFGHIJKLMNOP\n' > "$dir/settings.env"
  git -C "$dir" add settings.env
  report "aws key blocked" "blocked" "$(commit_result "$dir")"
}

test_allows_placeholder() {
  local dir="$WORK/placeholder"
  new_repo "$dir"
  printf 'password = changeme\n' > "$dir/settings.env"
  git -C "$dir" add settings.env
  report "placeholder allowed" "allowed" "$(commit_result "$dir")"
}

test_blocks_long_password() {
  local dir="$WORK/password"
  new_repo "$dir"
  printf 'password = hunter2hunter2\n' > "$dir/settings.env"
  git -C "$dir" add settings.env
  report "long password blocked" "blocked" "$(commit_result "$dir")"
}

test_blocks_private_key_header() {
  local dir="$WORK/pem"
  new_repo "$dir"
  printf 'private_key = -----BEGIN RSA PRIVATE KEY-----\n' > "$dir/deploy.env"
  git -C "$dir" add deploy.env
  report "pem header blocked" "blocked" "$(commit_result "$dir")"
}

test_blocks_aws_key
test_allows_placeholder
test_blocks_long_password
test_blocks_private_key_header

printf '\n%d passed, %d failed\n' "$passed" "$failed"
if [[ "$failed" -ne 0 ]]; then
  exit 1
fi
