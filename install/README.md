# Install KitchenHowl

KitchenHowl has two parts: a **server** that you host once, and the **apps** that connect to it.

- [1. Server](#1-server)
- [2. Android app (APK)](#2-android-app-apk)
- [3. Web app (PWA) on iPhone and iPad](#3-web-app-pwa-on-iphone-and-ipad)
- [4. Web app (PWA) on Android](#4-web-app-pwa-on-android)

## 1. Server

The server image contains the web app and the API. Example: [docker-compose.yml](docker-compose.yml).

1. Copy [docker-compose.yml](docker-compose.yml) into an empty folder.
2. Replace `PLEASE_CHANGE_ME` with a long random string, for example the output of `openssl rand -hex 32`.
3. Start it with `docker compose up -d`.
4. Open `http://<your server>:8080` and create the first account.

For phones, make the server reachable over **HTTPS**, usually through a reverse proxy that also forwards WebSockets
(path `/socket.io/`). Installing the web app needs HTTPS.

To update, run `docker compose pull && docker compose up -d`. Back up the volume first. To stay on one version,
replace `latest` with the tag of a commit from the
[container images](https://github.com/schnillerman/kitchenhowl/pkgs/container/kitchenhowl).

## 2. Android app (APK)

1. On the phone, open the [latest release](https://github.com/schnillerman/kitchenhowl/releases/latest).
2. Under **Assets**, download `app-arm64-v8a-release.apk` (almost every current phone). Older 32-bit devices need
   `app-armeabi-v7a-release.apk`, emulators and Intel or AMD devices `app-x86_64-release.apk`.
3. Open the downloaded file. Android asks once to allow installing apps from your browser or file manager: allow it,
   then choose **Install**.
4. Start KitchenHowl, enter the address of your server and sign in.

Updates: install the newer APK over the old one; your settings stay. KitchenHowl installs next to the official
KitchenOwl app.

## 3. Web app (PWA) on iPhone and iPad

There is no KitchenHowl app in the App Store. Use **Safari**:

1. Open the HTTPS address of your server in Safari.
2. Tap **Share** (depending on your tab layout, first the page menu button).
3. Choose **Add to Home Screen**. If it is missing, scroll down, tap **Edit Actions** and add it.
4. Keep **Open as Web App** on, if shown, and tap **Add**.

The web app updates itself the next time you open it after the server was updated.

## 4. Web app (PWA) on Android

Instead of the APK you can use the web app:

1. Open the HTTPS address of your server in Chrome.
2. Open the menu (three dots) and choose **Add to Home screen** (or **Install and create shortcut**), then
   **Install**.
