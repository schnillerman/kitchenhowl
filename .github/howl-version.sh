#!/bin/sh
# Name of this fork build in SemVer, e.g. 0.9.1+howl.1.2.abc1234 (release tag v0.9.1+howl.1.2, commit). Needs GH_TOKEN and, for "backend", the full history.
# App: the release tag on HEAD, plus HEAD.
# With the argument "backend": the last commit that changed the backend (tests aside) and the first
# release that contains it, so a release without backend changes keeps the backend's name.
# A commit without a release tag gets the newest milestone.
set -eu
if [ "${1:-}" = backend ]; then
  commit=$(git log -1 --format=%H -- backend ':(exclude)backend/tests')
  version=$(git tag --contains "$commit" --list 'v*+howl.*' | sort -V | head -n 1)
else
  commit=HEAD
  version=$(git tag --points-at HEAD --list 'v*+howl.*' | sort -V | tail -n 1)
fi
if [ -z "$version" ]; then
  version=$(curl -fsS -H "Authorization: Bearer $GH_TOKEN" \
    "https://api.github.com/repos/$GITHUB_REPOSITORY/milestones?state=all&per_page=100" \
    | jq -r '.[].title | select(test("[+]howl[.]"))' | sort -V | tail -n 1)
fi
test -n "$version"
echo "${version#v}.$(git rev-parse --short=7 "$commit")"
