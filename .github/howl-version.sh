#!/bin/sh
# Name of this fork build: release plus commit. Needs GH_TOKEN and, for "backend", the full history.
# App: the release tag on HEAD, plus HEAD.
# With the argument "backend": the last commit that changed the backend (tests aside) and the first
# release that contains it, so a release without backend changes keeps the backend's name.
# A commit without a release tag gets the newest milestone.
set -eu
if [ "${1:-}" = backend ]; then
  commit=$(git log -1 --format=%H -- backend ':(exclude)backend/tests')
  version=$(git tag --contains "$commit" --list '*-howl.*' | sort -V | head -n 1)
else
  commit=HEAD
  version=$(git tag --points-at HEAD --list '*-howl.*' | sort -V | tail -n 1)
fi
if [ -z "$version" ]; then
  version=$(curl -fsS -H "Authorization: Bearer $GH_TOKEN" \
    "https://api.github.com/repos/$GITHUB_REPOSITORY/milestones?state=all&per_page=100" \
    | jq -r '.[].title | select(test("-howl[.]"))' | sort -V | tail -n 1)
fi
echo "${version:-howl}+$(git rev-parse --short=7 "$commit")"
