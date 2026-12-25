#!/bin/sh
# README.md = the fork part (header.md) a separator and the upstream README, taken from the
# newest upstream commit that this branch contains. Needs the full history.
set -eu
git fetch -q https://github.com/TomBursch/kitchenowl main
base=$(git merge-base HEAD FETCH_HEAD)
body=$(git show "$base:README.md")
test -n "$body"
{ cat .github/fork-readme/header.md .github/fork-readme/separator.md; printf '%s\n' "$body"; } > README.md
