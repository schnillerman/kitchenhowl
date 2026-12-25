<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./docs/docs/img/icon.png">
    <img width="128" src="./docs/docs/img/logo.png" alt="KitchenHowl">
  </picture>
  <br>KitchenHowl
</h1>
<p align="center">A smart grocery list and recipe manager: <a href="https://github.com/TomBursch/kitchenowl">KitchenOwl</a> with additions.</p>

<h4 align="center">
  <a href="https://github.com/schnillerman/kitchenhowl/releases">Releases</a> |
  <a href="https://github.com/schnillerman/kitchenhowl/issues">Issues</a> |
  <a href="https://github.com/schnillerman/kitchenhowl/blob/main/TESTING.md">Try it</a> |
  <a href="https://docs.kitchenowl.org/latest/self-hosting/">Self-Hosting (upstream)</a>
</h4>

<p align="center">
  <a href="https://github.com/schnillerman/kitchenhowl/stargazers"><img alt="Stars" src="https://img.shields.io/github/stars/schnillerman/kitchenhowl" /></a>
  <a href="https://github.com/schnillerman/kitchenhowl/tags"><img alt="Release" src="https://img.shields.io/github/v/tag/schnillerman/kitchenhowl?filter=*howl*&label=release" /></a>
  <a href="https://github.com/schnillerman/kitchenhowl/actions/workflows/test-pipeline.yml"><img alt="Tests" src="https://github.com/schnillerman/kitchenhowl/actions/workflows/test-pipeline.yml/badge.svg" /></a>
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/github/license/schnillerman/kitchenhowl" /></a>
</p>

<p align="center">
  <a href="https://github.com/schnillerman/kitchenhowl/actions/workflows/build-kitchenhowl.yml"><img alt="Latest Android build" height="40" src="https://img.shields.io/badge/Android-latest%20APK%20build-3DDC84?style=for-the-badge&logo=android&logoColor=white" /></a>
  <a href="https://github.com/schnillerman/kitchenhowl/pkgs/container/kitchenhowl-backend"><img alt="Backend image" height="40" src="https://img.shields.io/badge/Backend-container%20image-2496ED?style=for-the-badge&logo=docker&logoColor=white" /></a>
</p>

<p align="center">Downloading the APK from a build run needs a GitHub login. The official iOS app works with this backend.</p>

## Additions to KitchenOwl v0.9.1

### v0.9.1+howl.1.2

| Change | Issue | Upstream |
|---|---|---|
| Only the ingredients of the current step in the cooking view | [#89](https://github.com/schnillerman/kitchenhowl/issues/89) | not yet |
| Long press opens the ingredient details in the recipe view | [#95](https://github.com/schnillerman/kitchenhowl/issues/95) | not yet |
| One bar for progress and step navigation when cooking | [#96](https://github.com/schnillerman/kitchenhowl/issues/96) | not yet |
| Current year in the copyright notice | [#145](https://github.com/schnillerman/kitchenhowl/issues/145) | not yet |
| The settings show which build app and server are | [#146](https://github.com/schnillerman/kitchenhowl/issues/146) | not yet |

### v0.9.1+howl.1.1

| Change | Issue | Upstream |
|---|---|---|
| A household is deleted when its last admin leaves, after a warning | [#87](https://github.com/schnillerman/kitchenhowl/issues/87) | not yet |
| Settings button in the navigation bar instead of the "More" menu | [#90](https://github.com/schnillerman/kitchenhowl/issues/90) | not yet |
| The recipe view toggle shows the target view | [#92](https://github.com/schnillerman/kitchenhowl/issues/92) | not yet |
| Deleting a household removes its data from the server | [#93](https://github.com/schnillerman/kitchenhowl/issues/93) | not yet |
| The last admin cannot remove their own admin right | [#94](https://github.com/schnillerman/kitchenhowl/issues/94) | not yet |
| The longest-standing member is promoted when the last admin deletes the account | [#99](https://github.com/schnillerman/kitchenhowl/issues/99) | not yet |

### v0.9.1+howl.1.0

| Change | Issue | Upstream pull request |
|---|---|---|
| No grey box in the household settings of release builds | [#46](https://github.com/schnillerman/kitchenhowl/issues/46) | [1306](https://redirect.github.com/TomBursch/kitchenowl/pull/1306), open |
| Sort shopping lists manually or alphabetically | [#58](https://github.com/schnillerman/kitchenhowl/issues/58) | [1307](https://redirect.github.com/TomBursch/kitchenowl/pull/1307), open |
| Choose the default shopping list | [#59](https://github.com/schnillerman/kitchenhowl/issues/59), [#60](https://github.com/schnillerman/kitchenhowl/issues/60) | [1308](https://redirect.github.com/TomBursch/kitchenowl/pull/1308), draft |
| Create categories on the item page | [#54](https://github.com/schnillerman/kitchenhowl/issues/54) | [1309](https://redirect.github.com/TomBursch/kitchenowl/pull/1309), open |
| "Add" button above the system navigation bar | [#47](https://github.com/schnillerman/kitchenhowl/issues/47) | [1310](https://redirect.github.com/TomBursch/kitchenowl/pull/1310), open |
| Visibility buttons on "Edit recipe" no longer cut off | [#53](https://github.com/schnillerman/kitchenhowl/issues/53) | [1311](https://redirect.github.com/TomBursch/kitchenowl/pull/1311), open |
| Error message and longer timeout when creating a household | [#48](https://github.com/schnillerman/kitchenhowl/issues/48) | [1326](https://redirect.github.com/TomBursch/kitchenowl/pull/1326), open |
| Recipe ingredients grouped by category | [#56](https://github.com/schnillerman/kitchenhowl/issues/56) | [1327](https://redirect.github.com/TomBursch/kitchenowl/pull/1327), open |
| Category of ingredients in the recipe editor | [#55](https://github.com/schnillerman/kitchenhowl/issues/55) | [1328](https://redirect.github.com/TomBursch/kitchenowl/pull/1328), draft |
| The new household stays open as edit page | [#50](https://github.com/schnillerman/kitchenhowl/issues/50) | [1329](https://redirect.github.com/TomBursch/kitchenowl/pull/1329), draft |
| Exported shopping lists are created on import | [#45](https://github.com/schnillerman/kitchenhowl/issues/45) | [1269](https://redirect.github.com/TomBursch/kitchenowl/pull/1269), open (by jayhemnani9910) |
| Server choice on the login page | [#44](https://github.com/schnillerman/kitchenhowl/issues/44) | not yet |
| APK with its own application id | [#42](https://github.com/schnillerman/kitchenhowl/issues/42) | fork only |

Database: the fork adds migrations (list sorting and default list). See upstream pull request 1307 for how to go back.

Planned changes are in the [open issues](https://github.com/schnillerman/kitchenhowl/issues).

---

The text below is the README of upstream KitchenOwl; its badges, store links and apps refer to upstream.

<h3 align="center">
 🍫 🥘 🍽
</h3>

KitchenOwl is a smart self-hosted grocery list and recipe manager. Easily add items to your shopping list before you go shopping. You can also create recipes and get suggestions on what you want to cook. Track your expenses so you know how much you've spent.

- Native Mobile/Web/Desktop apps with a great design
- Add items to your shopping list and sync them in real-time with multiple users
- Partial offline support, so you don't lose track of what to buy even when there is no signal
- Manage recipes and add them to your shopping list
- Share recipes with friends and family
- Create a meal plan to always know what you'll be eating
- Manage balances and track expenses of your household

Please keep in mind that this project is still in development.

For a full list check out the [website](https://kitchenowl.org). For a list of planned features, take a look at the [Roadmap](https://github.com/users/TomBursch/projects/1)!

## 📱 Screenshots

<table>
  <tr>
    <td><img alt="Groceries page" src="metadata/en-US/images/phoneScreenshots/groceries.png"/></td>
    <td><img alt="Recipe page" src="metadata/en-US/images/phoneScreenshots/recipe.png"/></td>
    <td><img alt="Plan page" src="metadata/en-US/images/phoneScreenshots/plan.png"/></td>
    <td><img alt="Expense page" src="metadata/en-US/images/phoneScreenshots/expenses.png"/></td>
   </tr>
</table>

## 🤖 App Install

Get it in your favorite store or find the current release for your operating system on the [releases page](https://github.com/TomBursch/kitchenowl/releases).

## 🚀 Get started

Please take a look at the [get started guide](https://docs.kitchenowl.org/latest/self-hosting/).

## 🙌 Contributing

From opening a bug report to creating a pull request: every contribution is appreciated and welcomed. If you're planning to implement a new feature or change the API please create an issue first. This way, we can ensure your work is not in vain.
For more information see [Contributing](CONTRIBUTING.md) or get in contact by joining our [Matrix space](https://matrix.to/#/#kitchenowl:matrix.org).

### 🌍 Translations

You can help translate the App into your language by using [Weblate](https://hosted.weblate.org/engage/kitchenowl/)!

<p align="center">
  <a href="https://hosted.weblate.org/engage/kitchenowl/">
    <img src="https://hosted.weblate.org/widgets/kitchenowl/-/kitchenowl/multi-auto.svg" alt="Translation status" />
  </a>
</p>

## 🛎️ Stay Up-to-Date

KitchenOwl is moving fast, to stay updated consider starring and watching the releases of this repository.

### 💬 Status

- [x] Public Alpha: Still working on stuff (rarely things might break)
- [ ] Public Beta: Stable and most planned features complete
- [ ] Public: Production-ready

## 📚 Related

- [Website](https://kitchenowl.org)
- [Docs](https://docs.kitchenowl.org)
- [KitchenOwl Backend](https://github.com/TomBursch/kitchenowl-backend) Repository
- [KitchenOwl Website](https://github.com/TomBursch/kitchenowl-website) Repository
- [KitchenOwl Python Client](https://github.com/TomBursch/kitchenowl-python) Repository
- [KitchenOwl Home Assistant Integration](https://github.com/TomBursch/kitchenowl-ha) Repository
- [DockerHub](https://hub.docker.com/r/tombursch/kitchenowl)
- [Recipe scrapers](https://github.com/hhursev/recipe-scrapers) used for scraping recipes from the web
- [Weblate](https://weblate.org/) is helping with continuous localization as part of their ongoing support for open-source software projects.

### 🔨 Built With

- [Flask](https://flask.palletsprojects.com/)
- [Flutter](https://flutter.dev/)
- [Docker](https://docs.docker.com/)

## 🍀 Contributors

<a href="https://github.com/tombursch/KitchenOwl/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=tombursch/KitchenOwl" />
</a>

## 📜 License

KitchenOwl is Free Software: You can use, study share and improve it at your will. Specifically you can redistribute and/or modify it under the terms of the AGPL-3.0 License.
