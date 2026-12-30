#!/usr/bin/env python3
"""Writes UPSTREAM.md: every issue and pull request of this fork that relates to upstream, and the way back."""
import json, os, re, urllib.request

FORK = os.environ["GITHUB_REPOSITORY"]
OWNER = FORK.split("/")[0]


def get(path):
    req = urllib.request.Request("https://api.github.com/" + path, headers={
        "User-Agent": "upstream-table", "Authorization": "Bearer " + os.environ["GITHUB_TOKEN"]})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def pages(path):
    out, page = [], 1
    while True:
        batch = get(f"{path}&per_page=100&page={page}")
        out += batch
        if len(batch) < 100:
            return out
        page += 1


def incoming(upstream):
    """(upstream number, fork number) for every upstream issue or pull request that mentions a fork item."""
    owner, repo = FORK.split("/")
    for kind in ("issues", "pullRequests"):
        cursor = None
        while True:
            query = """query($o:String!,$r:String!,$c:String){repository(owner:$o,name:$r){%s(first:100,after:$c){
                pageInfo{hasNextPage endCursor} nodes{number timelineItems(first:50,itemTypes:[CROSS_REFERENCED_EVENT]){
                nodes{... on CrossReferencedEvent{source{... on Issue{number repository{nameWithOwner}}
                ... on PullRequest{number repository{nameWithOwner}}}}}}}}}}""" % kind
            body = json.dumps({"query": query, "variables": {"o": owner, "r": repo, "c": cursor}}).encode()
            req = urllib.request.Request("https://api.github.com/graphql", data=body, headers={
                "User-Agent": "upstream-table", "Authorization": "Bearer " + os.environ["GITHUB_TOKEN"]})
            with urllib.request.urlopen(req, timeout=60) as r:
                data = json.load(r)["data"]["repository"][kind]
            for node in data["nodes"]:
                for event in node["timelineItems"]["nodes"]:
                    source = event.get("source") or {}
                    if (source.get("repository") or {}).get("nameWithOwner", "").lower() == upstream.lower():
                        yield source["number"], node["number"]
            if not data["pageInfo"]["hasNextPage"]:
                break
            cursor = data["pageInfo"]["endCursor"]


def main():
    upstream = get(f"repos/{FORK}")["parent"]["full_name"]
    name = re.escape(upstream)
    ref = re.compile(rf"(?:(?:redirect\.)?github\.com/{name}/(?:issues|pull)/|{name}#)(\d+)", re.I)
    back = re.compile(rf"{re.escape(FORK)}(?:/issues/|/pull/|#)(\d+)", re.I)
    fork = {i["number"]: i for i in pages(f"repos/{FORK}/issues?state=all")}
    up = {i["number"]: i for i in pages(f"repos/{upstream}/issues?state=all&creator={OWNER}")}
    rel, taken = {}, set()
    for n, item in fork.items():
        body = item.get("body") or ""
        for x in ref.findall(body):
            rel.setdefault(int(x), set()).add(n)
        taken |= {int(x) for x in re.findall(rf"^Upstream: https://github\.com/{name}/pull/(\d+)", body, re.M | re.I)}
    for n, item in up.items():
        rel.setdefault(n, set()).update(int(x) for x in back.findall(item.get("body") or "") if int(x) in fork)
    # links in comments of the fork, and mentions of fork items anywhere in upstream
    for c in pages(f"repos/{FORK}/issues/comments?sort=created"):
        n = int(c["issue_url"].rsplit("/", 1)[1])
        for x in ref.findall(c.get("body") or ""):
            if n in fork:
                rel.setdefault(int(x), set()).add(n)
    for x, n in incoming(upstream):
        if n in fork:
            rel.setdefault(x, set()).add(n)
    if os.path.exists("README.md"):
        with open("README.md", encoding="utf-8") as f:
            taken |= {int(x) for x in re.findall(r"taken over from \[upstream pull request (\d+)\]", f.read())}

    def link(n):
        kind = "pull" if "pull_request" in fork[n] else "issues"
        return f"[#{n}](https://github.com/{FORK}/{kind}/{n})"

    rows = {"Offered to upstream": [], "Taken over from upstream": [],
            "Other related upstream issues and pull requests": []}
    for n in sorted(rel, reverse=True):
        u = up.get(n) or get(f"repos/{upstream}/issues/{n}")
        pr = "pull_request" in u
        group = ("Offered to upstream" if u["user"]["login"] == OWNER else "Taken over from upstream"
                 if n in taken else "Other related upstream issues and pull requests")
        state = u["state"]
        if pr and (u["pull_request"] or {}).get("merged_at"):
            state = "merged"
        elif pr and state == "open" and u.get("draft"):
            state = "draft"
        items = sorted(rel[n])
        issues = [link(x) for x in items if "pull_request" not in fork[x]]
        pulls = [link(x) for x in items if "pull_request" in fork[x]]
        releases = sorted({(fork[x].get("milestone") or {}).get("title", "") for x in items} - {""})
        title = u["title"].replace("|", "\\|")
        rows[group].append(
            f"| [{'PR' if pr else 'Issue'} {n}](https://redirect.github.com/{upstream}/{'pull' if pr else 'issues'}/{n}) "
            f"| {title} | {state} | {', '.join(issues) or '—'} | {', '.join(pulls) or '—'} "
            f"| {', '.join(releases) or '—'} |")
    out = ["# Upstream references", "",
           f"Issues and pull requests of this fork that relate to [{upstream}](https://redirect.github.com/{upstream}), "
           "and the way back. Generated by a workflow; do not edit.", ""]
    for group, lines in rows.items():
        out += [f"## {group}", ""]
        out += ["| Upstream | Title | Upstream state | Fork issues | Fork PRs | Release |",
                "| --- | --- | --- | --- | --- | --- |", *lines] if lines else ["None."]
        out += [""]
    with open("UPSTREAM.md", "w", encoding="utf-8") as f:
        f.write("\n".join(out))
    print({k: len(v) for k, v in rows.items()})


main()
