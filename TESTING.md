# Testing the branch `main`

This branch is KitchenOwl v0.9.1 with the [additional features of KitchenHowl](https://github.com/schnillerman/kitchenhowl#readme).
Use a throwaway database: the fork adds database migrations (see [upstream pull request 1307](https://redirect.github.com/TomBursch/kitchenowl/pull/1307) for how to go back).

## Server and web app (Docker)

The [server image](https://github.com/schnillerman/kitchenhowl/pkgs/container/kitchenhowl) is built by the fork's [pipeline](https://github.com/schnillerman/kitchenhowl/actions/workflows/test-pipeline.yml); no login is needed to pull it. It serves the API and the web app with all
additional features of the fork, both on port 8080. (The
[backend image](https://github.com/schnillerman/kitchenhowl/pkgs/container/kitchenhowl-backend) is the API alone.) Save [docker-compose.yml](install/docker-compose.yml), set `JWT_SECRET_KEY` (for
example from `openssl rand -hex 32`) and start it:

```bash
docker compose -f install/docker-compose.yml up -d
```

The first start takes a few minutes. Remove the test data afterwards with `docker compose -f install/docker-compose.yml
down -v`.

## Web app (browser, iOS home screen)

Open `http://<address of the Docker host>:8080` in a browser. On an iPhone or iPad, open it in Safari and choose
Share > Add to Home Screen: KitchenHowl then starts with its own icon and without the browser bar. Login with OIDC
needs `FRONT_URL` set to this address and `<FRONT_URL>/signin/redirect` allowed as redirect URI at the provider.

## App (Android)

**Prebuilt:** open the latest successful run of
[Build KitchenHowl APK](https://github.com/schnillerman/kitchenhowl/actions/workflows/build-kitchenhowl.yml)
(a GitHub login is needed to download), take the artifact `kitchenhowl-apk` and install the file for your
processor (usually `arm64-v8a`). It uses its own application id, so it installs next to the official app.

**From source:** `cd kitchenowl && flutter pub get && flutter build apk --debug`. The debug build uses the official
application id, so uninstall the official app first or use an emulator. (A release build needs your own
`android/key.properties`.)

In the app choose "Own server" and enter `http://<address of the Docker host>:8080`.
