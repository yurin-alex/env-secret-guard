# env-secret-guard

A pre-commit guard that stops staged secrets from reaching a commit. It reads
the added lines of every staged text file, compares them against a fixed list of
credential patterns, and refuses the commit when a value looks live.

## How it behaves

- Reads staged changes with `git diff --cached -U0`, so untouched lines are ignored.
- Covers AWS keys, GitHub tokens, Slack tokens, PEM headers, and long passwords.
- Skips any line matching a rule in `.envguard-allow`, one regex per line.
- Prints each offending file and line, then exits 1 to abort the commit.
- Never rewrites files and never touches the network.

## Install

```sh
./bin/install-hooks.sh
```

The installer marks `hooks/pre-commit` executable and points `core.hooksPath`
at `hooks/`. Run it from the repository root.

## Usage

After installation the guard runs on its own:

```sh
git add config/settings.env
git commit -m "add settings"
# config/settings.env
#   aws_access_key_id = AKIA...
# Commit blocked: secret-like values detected above.
```

To accept a known-safe value, append a rule to `.envguard-allow`:

```
password[[:space:]]*[:=][[:space:]]*(changeme|placeholder)
```

## Caveats

- Matching is regex only; entropy scoring is out of scope.
- Binary files and very large diffs are not inspected.
- The allowlist is plain text, so review it like code.

## Tests

```sh
./tests/run-tests.sh
```
