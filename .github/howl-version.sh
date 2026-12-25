#!/bin/sh
# Name of this fork build: the release tag on the commit, else the newest milestone, plus the commit.
# With the argument "backend" the upstream app version is replaced by the backend's API version
# (0.9.1-howl.1.2+abc1234 -> 128-howl.1.2+abc1234). Needs GH_TOKEN.
set -eu
version=$(git tag --points-at HEAD --list '*-howl.*' | sort -V | tail -n 1)
if [ -z "$version" ]; then
  version=$(curl -fsS -H "Authorization: Bearer $GH_TOKEN" \
    "https://api.github.com/repos/$GITHUB_REPOSITORY/milestones?state=all&per_page=100" \
    | jq -r '.[].title | select(test("-howl[.]"))' | sort -V | tail -n 1)
fi
version=${version:-howl}
if [ "${1:-}" = backend ]; then
  api=$(sed -n 's/^BACKEND_VERSION = \([0-9][0-9]*\).*/\1/p' "$(dirname "$0")/../backend/app/config.py")
  test -n "$api"
  case $version in
    *-howl*) version=$api-howl${version#*-howl} ;;
    *) version=$api-howl ;;
  esac
fi
echo "$version+$(git rev-parse --short=7 HEAD)"
