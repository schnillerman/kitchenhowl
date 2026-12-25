# Testing the branch `main`

This branch is KitchenOwl v0.9.1 with the [additional features of KitchenHowl](https://github.com/schnillerman/kitchenhowl#readme).
Use a throwaway database: the fork adds database migrations (see [upstream pull request 1307](https://redirect.github.com/TomBursch/kitchenowl/pull/1307) for how to go back).

## Backend (Docker)

The [backend image](https://github.com/schnillerman/kitchenhowl/pkgs/container/kitchenhowl-backend) is built by the fork's [pipeline](https://github.com/schnillerman/kitchenhowl/actions/workflows/test-pipeline.yml); no login is needed to pull it. It serves the API with all
additional features of the fork. Save [docker-compose-howl.yml](docker-compose-howl.yml), set `JWT_SECRET_KEY` (for
example from `openssl rand -hex 32`) and start it:

```bash
docker compose -f docker-compose-howl.yml up -d
```

The first start takes a few minutes. Remove the test data afterwards with `docker compose -f docker-compose-howl.yml
down -v`.

## App (Android)

**Prebuilt:** open the latest successful run of
[Build KitchenHowl APK](https://github.com/schnillerman/kitchenhowl/actions/workflows/build-kitchenhowl.yml)
(a GitHub login is needed to download), take the artifact `kitchenhowl-apk` and install the file for your
processor (usually `arm64-v8a`). It uses its own application id, so it installs next to the official app.

**From source:** `cd kitchenowl && flutter pub get && flutter build apk --debug`. The debug build uses the official
application id, so uninstall the official app first or use an emulator. (A release build needs your own
`android/key.properties`.)

In the app choose "Own server" and enter `http://<address of the Docker host>:8080`.
