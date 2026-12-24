# Testing the branch `release`

This branch is KitchenOwl v0.9.1 plus the changes of my open pull requests to
[TomBursch/kitchenowl](https://github.com/TomBursch/kitchenowl/pulls?q=is%3Apr+author%3Aschnillerman),
pull request 1269 by jayhemnani9910 (create exported shopping lists on import) and a server selection page in the app.
It exists so that the combined state can be tried out. The topics and their state are listed in the
[README](https://github.com/schnillerman/kitchenhowl#readme) and the
[issues](https://github.com/schnillerman/kitchenhowl/issues). Use a throwaway database: the branch adds database
migrations (see pull request 1307 for how to go back).

## Backend (Docker)

```bash
git clone --branch release https://github.com/schnillerman/kitchenhowl.git
cd kitchenhowl
docker build -t kitchenowl-test-backend backend
docker run --rm -p 8080:8080 -e JWT_SECRET_KEY="$(openssl rand -hex 32)" -v kitchenowl-test-data:/data \
  kitchenowl-test-backend --ini wsgi.ini:web --gevent 100
```

`wsgi.ini:web` serves the API over HTTP on port 8080, without the web interface. The first start takes a while.
Remove the test data afterwards with `docker volume rm kitchenowl-test-data`.

## App (Android)

**Prebuilt:** open the latest successful run of
[Build KitchenHowl APK](https://github.com/schnillerman/kitchenhowl/actions/workflows/build-kitchenhowl.yml)
(a GitHub login is needed to download), take the artifact `kitchenhowl-apk` and install the file for your
processor (usually `arm64-v8a`). It uses its own application id, so it installs next to the official app.

**From source:** `cd kitchenowl && flutter pub get && flutter build apk --debug`. The debug build uses the official
application id, so uninstall the official app first or use an emulator. (A release build needs your own
`android/key.properties`.)

In the app choose "Own server" and enter `http://<address of the Docker host>:8080`.
