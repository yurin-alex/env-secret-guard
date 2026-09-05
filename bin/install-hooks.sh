#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$ROOT" ]]; then
  printf 'install-hooks: run inside a git repository\n' >&2
  exit 1
fi

target="$ROOT/hooks/pre-commit"
if [[ ! -f "$target" ]]; then
  printf 'install-hooks: missing %s\n' "$target" >&2
  exit 1
fi

chmod +x "$target"

allow="$ROOT/.envguard-allow"
if [[ ! -f "$allow" ]]; then
  {
    printf '# One extended regular expression per line.\n'
    printf '# Matches here are treated as intentional and skipped.\n'
  } > "$allow"
fi

existing="$(git -C "$ROOT" config --get core.hooksPath || true)"
if [[ -n "$existing" && "$existing" != "hooks" ]]; then
  printf 'install-hooks: core.hooksPath is already %s\n' "$existing" >&2
  printf 'install-hooks: merge the guard into that directory by hand\n' >&2
  exit 2
fi

git -C "$ROOT" config core.hooksPath hooks
printf 'Installed pre-commit guard at %s\n' "$target"
printf 'Allowlist file: %s\n' "$allow"
