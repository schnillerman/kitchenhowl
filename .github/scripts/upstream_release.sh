#!/usr/bin/env bash
# Opens a pull request that merges the latest upstream release into main of this fork. It never merges the pull
# request, publishes or deploys. A release that cannot be merged or pushed is reported in one issue.
# Environment: GH_TOKEN, GH_REPO (this fork), UPSTREAM (owner/repo), LABEL, CI_WORKFLOWS (files to start on the new
# branch), MIGRATIONS (pathspec of the database migrations).
set -euo pipefail

# one issue per title, whatever its state
open_issue() {
	local titles
	titles=$(gh issue list --state all --limit 5000 --json title --jq '.[].title')
	if grep -qxF -- "$1" <<<"$titles"; then
		echo "issue exists already: $1"
		return 0
	fi
	gh issue create --title "$1" --label "$LABEL" --body "$2"
}

bullets() {
	if [ -n "$1" ]; then sed 's/.*/- `&`/' <<<"$1"; else echo "None."; fi
}

main() {
	local tag commit branch prs base url workflows added migrations conflicts out body failed w

	tag=$(gh api "repos/$UPSTREAM/releases/latest" --jq .tag_name)
	git check-ref-format "refs/tags/$tag"
	git fetch -q --no-tags "https://github.com/$UPSTREAM.git" "+refs/tags/$tag:refs/upstream-release"
	commit=$(git rev-parse 'refs/upstream-release^{commit}')
	if git merge-base --is-ancestor "$commit" HEAD; then
		echo "main contains $tag already"
		return 0
	fi

	branch="upstream/$tag"
	if [ -n "$(git ls-remote --heads origin "refs/heads/$branch")" ]; then
		echo "branch $branch exists already"
		return 0
	fi
	prs=$(gh pr list --state all --head "$branch" --json number --jq length)
	if [ "$prs" != 0 ]; then
		echo "there was a pull request for $branch already"
		return 0
	fi

	url="https://redirect.github.com/$UPSTREAM/releases/tag/$tag"
	base=$(git merge-base HEAD "$commit")
	workflows=$(git diff --name-only "$base" "$commit" -- .github/workflows)
	added=$(git diff --name-only --diff-filter=A "$base" "$commit" -- "$MIGRATIONS")

	git config user.name 'github-actions[bot]'
	git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
	git switch -q -c "$branch"
	git merge -q --no-ff --no-commit "$commit" || true
	git rev-parse -q --verify MERGE_HEAD >/dev/null

	# the workflow token cannot push changes of workflow files, and new upstream workflows must not start here:
	# the fork keeps its own
	git rm -rqf --ignore-unmatch -- .github/workflows
	git checkout -q HEAD -- .github/workflows

	conflicts=$(git diff --name-only --diff-filter=U)
	if [ -n "$conflicts" ]; then
		git merge --abort
		open_issue "Upstream release $tag: merge conflicts" \
			"Opened automatically by the workflow \"Fork upstream release\".

The upstream release [$tag]($url) does not merge into \`main\` without conflicts, so there is no branch and no pull request.

### Conflicting files
$(bullets "$(head -n 200 <<<"$conflicts")")

### Next step
Merge the tag \`$tag\` of $UPSTREAM into a branch \`$branch\` by hand, resolve the conflicts and open a pull request into \`main\`. Keep the workflow files of the fork."
		return 0
	fi
	git commit -q -m "chore: merge upstream release $tag"

	if ! out=$(git push origin "HEAD:refs/heads/$branch" 2>&1); then
		echo "$out"
		grep -qE 'refusing to allow .*workflow' <<<"$out" || return 1
		open_issue "Upstream release $tag: push rejected, workflow permission needed" \
			"Opened automatically by the workflow \"Fork upstream release\".

The upstream release [$tag]($url) merges cleanly, but GitHub rejected the push of \`$branch\`: the history contains upstream changes of workflow files, and the token of the workflow may not push them.

### Next step
Either add the repository secret \`UPSTREAM_RELEASE_TOKEN\` (fine-grained personal access token for this repository only, with Contents and Workflows set to read and write) and run the workflow again, or merge the tag by hand."
		return 0
	fi

	migrations=NO
	if [ -n "$added" ]; then
		migrations="YES - $(paste -s -d ' ' <<<"$added")"
	fi
	body=$(<.github/upstream-release-pr.md)
	body=${body//'{{TAG}}'/"$tag"}
	body=${body//'{{URL}}'/"$url"}
	body=${body//'{{COMMIT}}'/"$commit"}
	body=${body//'{{MIGRATIONS}}'/"$migrations"}
	body=${body//'{{WORKFLOWS}}'/"$(bullets "$workflows")"}

	if ! gh pr create --base main --head "$branch" --title "Merge upstream release $tag" --label "$LABEL" --body "$body"; then
		# without a pull request the branch would block every later run
		git push -q origin --delete "$branch"
		echo '::error::could not open the pull request; is "Allow GitHub Actions to create and approve pull requests" on?'
		return 1
	fi

	# pushes and pull requests of the workflow token start no CI by themselves (pull_request runs wait for approval)
	failed=0
	for w in $CI_WORKFLOWS; do
		gh workflow run "$w" --ref "$branch" || {
			echo "::error::could not start $w on $branch"
			failed=1
		}
	done
	return "$failed"
}

main
