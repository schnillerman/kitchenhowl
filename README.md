<h1 align="center">
  <img width="200" src=".github/fork-readme/logo.jpg" alt="KitchenHowl">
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

## ✨ What KitchenHowl adds

Everything you know from KitchenOwl 0.9.1, plus:

### 🛒 Shopping your way
- **Your order:** sort shopping lists by hand or alphabetically and choose your default list
- **Quick categories:** create them right on the item page
- **Nothing lost:** imported households bring all their exported lists

### 👩‍🍳 Cooking without scrolling around
- **Just what you need now:** every step shows only its own ingredients
- **One bar** for progress and step navigation
- **Tidy recipes:** ingredients grouped by category, editable in the recipe editor and view
- **Long press** an ingredient for its details

### 🏠 Households that clean up after themselves
- **No orphans:** when the last admin leaves, you are warned and the household is removed with all its data
- **Always an admin:** the last admin right cannot be removed; on account deletion the longest-standing member takes over
- **Keep editing** a new household right after creating it

### 📱 Polish
- **Settings** one tap away in the navigation bar
- **Choose your server** on the login page
- **Fixed:** grey household settings, hidden "Add" and visibility buttons, silent failures when creating a household
- **Know your build:** app and server version are shown in the settings

Details per version: [releases](https://github.com/schnillerman/kitchenhowl/releases) and [issues](https://github.com/schnillerman/kitchenhowl/issues?q=is%3Aissue). Most changes are
[offered to upstream](https://github.com/TomBursch/kitchenowl/pulls?q=is%3Apr+author%3Aschnillerman) or will be.

> **Switching a server:** the fork adds database migrations (list sorting and default list);
> [upstream pull request 1307](https://redirect.github.com/TomBursch/kitchenowl/pull/1307) describes how to go back.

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
