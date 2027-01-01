Opened automatically by the workflow "Fork upstream release": merges the upstream release [{{TAG}}]({{URL}}) (commit {{COMMIT}}) into `main`. The workflow merges no pull request, publishes nothing and deploys nothing.

### Check before merging
- [ ] CI is green: the runs started by the workflow are listed under the checks of the head commit; the `pull_request` runs wait for "Approve workflows to run".
- [ ] New upstream database migrations: {{MIGRATIONS}}. `backend/migrations/versions` keeps a single Alembic head; upgrade and downgrade work with existing data.
- [ ] Versions: `version` in `kitchenowl/pubspec.yaml`, `BACKEND_VERSION` and `MIN_FRONTEND_VERSION` in `backend/app/config.py`.
- [ ] Compatibility: older apps, the official iOS app included, work with the new server, and the new app works with older servers.
- [ ] Files of the fork that name the upstream version: `README.md` and `.github/fork-readme/header.md`, `TESTING.md`, `TEST-STATUS.md`.
- [ ] Next release tag `vX.Y.Z+howl.1.0` for upstream vX.Y.Z, with notes in `.github/release-notes/`.
- [ ] Merging into `main` starts "Publish main", which builds and publishes the image.

### Upstream workflow changes left out
The fork keeps its own `.github/workflows`. Upstream changes of these files that the merge leaves out (port by hand what is wanted):

{{WORKFLOWS}}
