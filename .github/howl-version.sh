#!/bin/sh
# Name of this fork build, shared by the app and the backend image: the release tag on the commit,
# else the newest milestone, plus the commit. Needs GH_TOKEN.
set -eu
version=$(git tag --points-at HEAD --list '*-howl.*' | sort -V | tail -n 1)
if [ -z "$version" ]; then
  version=$(curl -fsS -H "Authorization: Bearer $GH_TOKEN" \
    "https://api.github.com/repos/$GITHUB_REPOSITORY/milestones?state=all&per_page=100" \
    | jq -r '.[].title | select(test("-howl[.]"))' | sort -V | tail -n 1)
fi
echo "${version:-howl}+$(git rev-parse --short=7 HEAD)"
