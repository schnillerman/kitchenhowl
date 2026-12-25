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

