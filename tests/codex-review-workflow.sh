#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
workflow=.github/workflows/codex-review-reusable.yml

# Pin the entire definition. A single literal false job condition prevents
# runner assignment for every event, including trusted matching comments.
# No alternate jobs, expressions, secret references or actions are allowed.
if ! diff -u --label expected --label "$workflow" - "$workflow" <<'YAML'
name: CLI review disabled

on:
  workflow_call:
    secrets:
      CODEX_AUTH:
        required: true

permissions: {}

jobs:
  cli-disabled-notice:
    name: CLI review disabled (skipped, no review performed)
    # Native cloud review is the review of record. GitHub evaluates this
    # before runner assignment. The runner and no-op only satisfy job syntax.
    if: ${{ false }}
    runs-on: ubuntu-latest
    steps:
      - run: ':'
YAML
then
  echo 'not ok - expected exactly one permanently skipped placeholder' >&2
  exit 1
fi
echo 'ok 1 - only required CODEX_AUTH declared, no inputs, outputs or token permissions'
echo 'ok 2 - sole job always skipped before runner assignment, only shell no-op allowed'

# Existing callers supply the prefix. Keep the absence of review explicit.
job_name=$(sed -n 's/^    name: //p' "$workflow")
[[ "review / $job_name" == 'review / CLI review disabled (skipped, no review performed)' ]]
if grep -Eiq 'clean|no findings|approved|passed review' "$workflow"; then
  echo 'not ok - unexpected verdict language' >&2
  exit 1
fi
echo 'ok 3 - check explicitly says disabled with no review performed and no verdict'
