#!/bin/sh
# README.md = the fork part (header.md) plus the upstream README without its header, taken from the
# newest upstream commit that this branch contains. Needs the full history.
set -eu
git fetch -q https://github.com/TomBursch/kitchenowl main
base=$(git merge-base HEAD FETCH_HEAD)
body=$(git show "$base:README.md" | sed -n '/^<h3 align="center">/,$p')
test -n "$body"
{ cat .github/fork-readme/header.md; printf '%s\n' "$body"; } > README.md
