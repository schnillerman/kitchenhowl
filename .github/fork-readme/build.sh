#!/bin/sh
# README.md = the fork part (header.md) a separator and the upstream README, taken from the
# newest upstream commit that this branch contains. Needs the full history.
set -eu
git fetch -q https://github.com/TomBursch/kitchenowl main 'refs/tags/v*:refs/tags/v*'
base=$(git merge-base HEAD FETCH_HEAD)
body=$(git show "$base:README.md")
test -n "$body"
# newest upstream release this branch contains, for @UPSTREAM@ in the fork part
tag=$(git describe --tags --abbrev=0 --match 'v*' --exclude '*howl*' "$base")
{ sed "s/@UPSTREAM@/$tag/g" .github/fork-readme/header.md; cat .github/fork-readme/separator.md; printf '%s\n' "$body"; } > README.md
