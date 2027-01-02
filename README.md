<h1 align="center">
  <img width="200" src=".github/fork-readme/logo.jpg" alt="KitchenHowl">
  <br>KitchenHowl
</h1>
<p align="center">A smart grocery list and recipe manager: <a href="https://github.com/TomBursch/kitchenowl">KitchenOwl</a> on steroids.</p>
<p align="center">The app is called KitchenHowl, among other things so that it can be installed next to the official KitchenOwl app.</p>

<h3 align="center">📦 <a href="install/README.md">Install KitchenHowl</a>: server with Docker Compose · Android APK · web app for iPhone, iPad and Android</h3>

<p align="center"><a href="UPSTREAM.md">Upstream references</a>: the issues and pull requests of this fork and their upstream counterparts.</p>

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
  <a href="https://github.com/schnillerman/kitchenhowl/pkgs/container/kitchenhowl"><img alt="Server image" height="40" src="https://img.shields.io/badge/Server%20and%20web%20app-container%20image-2496ED?style=for-the-badge&logo=docker&logoColor=white" /></a>
</p>

<p align="center">Downloading the APK from a build run needs a GitHub login.</p>

> 🍏 **iOS:** there is no KitchenHowl app in the App Store. Apple's restrictive policy and the hurdles of app
> development (a paid developer account, forks being difficult and so on) stand in the way. Instead, the server image
> serves KitchenHowl as a web app: open your server in Safari and choose Share > Add to Home Screen. The
> [official KitchenOwl iOS app](https://apps.apple.com/app/kitchenowl/id1557453670) works with the same server too,
> and the server is kept compatible with it.

## ✨ Features added to KitchenOwl v0.9.1

### 🛒 Shopping your way
| Feature | KitchenHowl | KitchenOwl upstream |
|---|:---:|:---:|
| **Your order:** sort shopping lists by hand or alphabetically | Issues: [#58](https://github.com/schnillerman/kitchenhowl/issues/58)<br>PRs: [✅ #32](https://github.com/schnillerman/kitchenhowl/pull/32) | Issues: [#358](https://redirect.github.com/TomBursch/kitchenowl/issues/358), [#159](https://redirect.github.com/TomBursch/kitchenowl/issues/159), [#332](https://redirect.github.com/TomBursch/kitchenowl/issues/332)<br>PRs: [🔄 pull request #1307](https://redirect.github.com/TomBursch/kitchenowl/pull/1307) |
| **Your list first:** choose the default shopping list | Issues: [#59](https://github.com/schnillerman/kitchenhowl/issues/59), [#60](https://github.com/schnillerman/kitchenhowl/issues/60)<br>PRs: [✅ #33](https://github.com/schnillerman/kitchenhowl/pull/33) | Issues: [#1332](https://redirect.github.com/TomBursch/kitchenowl/issues/1332)<br>PRs: [🔄 pull request #1308](https://redirect.github.com/TomBursch/kitchenowl/pull/1308) |
| **Your store's layout:** an own category order per shopping list | Issues: [#61](https://github.com/schnillerman/kitchenhowl/issues/61)<br>PRs: [✅ #174](https://github.com/schnillerman/kitchenhowl/pull/174), [✅ #177](https://github.com/schnillerman/kitchenhowl/pull/177) | Issues: [#331](https://redirect.github.com/TomBursch/kitchenowl/issues/331) |
| **Only what this store sells:** show or hide categories per shopping list; hiding one removes its items from that list, after asking | Issues: [#210](https://github.com/schnillerman/kitchenhowl/issues/210), [#332](https://github.com/schnillerman/kitchenhowl/issues/332)<br>PRs: [✅ #215](https://github.com/schnillerman/kitchenhowl/pull/215), ✅ [#339](https://github.com/schnillerman/kitchenhowl/pull/339) | — |
| **Categories on the spot:** add, rename or delete categories right from a shopping list, with a warning that all lists change | Issues: [#211](https://github.com/schnillerman/kitchenhowl/issues/211)<br>PRs: [✅ #216](https://github.com/schnillerman/kitchenhowl/pull/216) | — |
| **Quick categories:** create them right on the item page | Issues: [#54](https://github.com/schnillerman/kitchenhowl/issues/54)<br>PRs: [✅ #143](https://github.com/schnillerman/kitchenhowl/pull/143) | Issues: [#327](https://redirect.github.com/TomBursch/kitchenowl/issues/327)<br>PRs: [🔄 pull request #1309](https://redirect.github.com/TomBursch/kitchenowl/pull/1309) |
| **Nothing lost:** imported households bring all their exported lists | Issues: [#45](https://github.com/schnillerman/kitchenhowl/issues/45)<br>PRs: [✅ #180](https://github.com/schnillerman/kitchenhowl/pull/180) | Issues: [#613](https://redirect.github.com/TomBursch/kitchenowl/issues/613)<br>PRs: [🔄 pull request #1269](https://redirect.github.com/TomBursch/kitchenowl/pull/1269) |
| **Moves with you:** export and import keep the category order of the household and of each shopping list, and the categories hidden in a list | Issues: [#86](https://github.com/schnillerman/kitchenhowl/issues/86), [#214](https://github.com/schnillerman/kitchenhowl/issues/214)<br>PRs: [✅ #203](https://github.com/schnillerman/kitchenhowl/pull/203), [✅ #217](https://github.com/schnillerman/kitchenhowl/pull/217) | — |
| **Sort in one go:** change the category of several items at once | Issues: [#212](https://github.com/schnillerman/kitchenhowl/issues/212)<br>PRs: [✅ #213](https://github.com/schnillerman/kitchenhowl/pull/213) | — |
| **Deleted stays deleted:** deleted categories and category changes made over MCP are no longer undone for default items at the next server start | Issues: [#407](https://github.com/schnillerman/kitchenhowl/issues/407)<br>PRs: [✅ #409](https://github.com/schnillerman/kitchenhowl/pull/409) | — |
| **Fresh balances:** the balance bars update right after an expense is changed or deleted | Issues: [#225](https://github.com/schnillerman/kitchenhowl/issues/225)<br>PRs: [✅ #226](https://github.com/schnillerman/kitchenhowl/pull/226) | Issues: [#1342](https://redirect.github.com/TomBursch/kitchenowl/issues/1342)<br>PRs: [🔄 pull request #1343](https://redirect.github.com/TomBursch/kitchenowl/pull/1343) |
| **List row:** the selected shopping list stays in view, the row fades at its edges | Issues: [#230](https://github.com/schnillerman/kitchenhowl/issues/230)<br>PRs: [✅ #231](https://github.com/schnillerman/kitchenhowl/pull/231) | Issues: [#1344](https://redirect.github.com/TomBursch/kitchenowl/issues/1344)<br>PRs: [🔄 pull request #1345](https://redirect.github.com/TomBursch/kitchenowl/pull/1345) |
| **Instantly there:** a new item shows up right after adding it, also offline (taken over from [upstream pull request 1347](https://redirect.github.com/TomBursch/kitchenowl/pull/1347)) | PRs: [✅ #236](https://github.com/schnillerman/kitchenhowl/pull/236) | Issues: [#1346](https://redirect.github.com/TomBursch/kitchenowl/issues/1346)<br>PRs: [🔄 pull request #1347](https://redirect.github.com/TomBursch/kitchenowl/pull/1347) |
| **Right list, right store:** move several items to another shopping list; an item already there keeps both descriptions | Issues: [#63](https://github.com/schnillerman/kitchenhowl/issues/63)<br>PRs: [✅ #259](https://github.com/schnillerman/kitchenhowl/pull/259) | Issues: [#357](https://redirect.github.com/TomBursch/kitchenowl/issues/357), [#985](https://redirect.github.com/TomBursch/kitchenowl/issues/985) |
| **Available everywhere:** every household has an Omni list whose items appear in every shopping list, in its categories and with an octopus symbol; the Omni list itself is shown as that symbol only, always in first place; a switch in the household settings hides it, and apps without Omni support then no longer get it | Issues: [#266](https://github.com/schnillerman/kitchenhowl/issues/266), [#332](https://github.com/schnillerman/kitchenhowl/issues/332), [#358](https://github.com/schnillerman/kitchenhowl/issues/358)<br>PRs: [✅ #289](https://github.com/schnillerman/kitchenhowl/pull/289), ✅ [#339](https://github.com/schnillerman/kitchenhowl/pull/339), ✅ [#359](https://github.com/schnillerman/kitchenhowl/pull/359) | Issues: [#343](https://redirect.github.com/TomBursch/kitchenowl/issues/343) |
| **Clear target:** choose the list of a recipe from a drop-down | Issues: [#258](https://github.com/schnillerman/kitchenhowl/issues/258)<br>PRs: [✅ #260](https://github.com/schnillerman/kitchenhowl/pull/260) | — |
| **Titled cooking view:** title bar "Preparation" | Issues: [#251](https://github.com/schnillerman/kitchenhowl/issues/251)<br>PRs: [✅ #256](https://github.com/schnillerman/kitchenhowl/pull/256) | — |
| **Done shopping:** check off all items at once, shared ones included | Issues: [#64](https://github.com/schnillerman/kitchenhowl/issues/64)<br>PRs: [✅ #265](https://github.com/schnillerman/kitchenhowl/pull/265) | Issues: [#368](https://redirect.github.com/TomBursch/kitchenowl/issues/368) |
| **New list on the spot:** create a shopping list from the list screen | Issues: [#98](https://github.com/schnillerman/kitchenhowl/issues/98)<br>PRs: [✅ #267](https://github.com/schnillerman/kitchenhowl/pull/267) | — |
| **Fresh start:** recent items come back without their last quantity | Issues: [#65](https://github.com/schnillerman/kitchenhowl/issues/65)<br>PRs: [✅ #272](https://github.com/schnillerman/kitchenhowl/pull/272) | Issues: [#370](https://redirect.github.com/TomBursch/kitchenowl/issues/370) |
| **Find it fast:** list the categories in the household settings alphabetically | Issues: [#62](https://github.com/schnillerman/kitchenhowl/issues/62)<br>PRs: [✅ #276](https://github.com/schnillerman/kitchenhowl/pull/276) | Issues: [#328](https://redirect.github.com/TomBursch/kitchenowl/issues/328) |
| **Found in every list:** list the categories of a shopping list alphabetically | Issues: [#291](https://github.com/schnillerman/kitchenhowl/issues/291)<br>PRs: [✅ #292](https://github.com/schnillerman/kitchenhowl/pull/292) | Issues: [#328](https://redirect.github.com/TomBursch/kitchenowl/issues/328) |
| **Shown first:** the categories of a shopping list list the hidden ones below the shown ones, each group in its order | Issues: [#338](https://github.com/schnillerman/kitchenhowl/issues/338)<br>PRs: [✅ #340](https://github.com/schnillerman/kitchenhowl/pull/340) | — |
| **Calm switching:** hiding categories works without an error message on a slow server | Issues: [#220](https://github.com/schnillerman/kitchenhowl/issues/220), [#221](https://github.com/schnillerman/kitchenhowl/issues/221)<br>PRs: [✅ #223](https://github.com/schnillerman/kitchenhowl/pull/223) | — |

### 👩‍🍳 Cooking without scrolling around
| Feature | KitchenHowl | KitchenOwl upstream |
|---|:---:|:---:|
| **Just what you need now:** every step shows only its own ingredients | Issues: [#89](https://github.com/schnillerman/kitchenhowl/issues/89)<br>PRs: [✅ #137](https://github.com/schnillerman/kitchenhowl/pull/137) | — |
| **One bar** for progress and step navigation | Issues: [#96](https://github.com/schnillerman/kitchenhowl/issues/96)<br>PRs: [✅ #138](https://github.com/schnillerman/kitchenhowl/pull/138) | — |
| **Tidy recipes:** ingredients grouped by category | Issues: [#56](https://github.com/schnillerman/kitchenhowl/issues/56)<br>PRs: [✅ #25](https://github.com/schnillerman/kitchenhowl/pull/25) | PRs: [🔄 pull request #1327](https://redirect.github.com/TomBursch/kitchenowl/pull/1327) |
| Edit ingredient categories in the recipe editor | Issues: [#55](https://github.com/schnillerman/kitchenhowl/issues/55)<br>PRs: [✅ #144](https://github.com/schnillerman/kitchenhowl/pull/144) | Issues: [#369](https://redirect.github.com/TomBursch/kitchenowl/issues/369)<br>PRs: [🔄 pull request #1328](https://redirect.github.com/TomBursch/kitchenowl/pull/1328) |
| **Long press** an ingredient for its details | Issues: [#95](https://github.com/schnillerman/kitchenhowl/issues/95)<br>PRs: [✅ #25](https://github.com/schnillerman/kitchenhowl/pull/25) | Issues: [#1290](https://redirect.github.com/TomBursch/kitchenowl/issues/1290) |
| **Aisle by aisle:** recipe ingredient groups follow the category order of the list you add them to, the last one chosen on the device | Issues: [#97](https://github.com/schnillerman/kitchenhowl/issues/97)<br>PRs: [✅ #200](https://github.com/schnillerman/kitchenhowl/pull/200), [✅ #205](https://github.com/schnillerman/kitchenhowl/pull/205) | Issues: [#914](https://redirect.github.com/TomBursch/kitchenowl/issues/914) |
| **Your pick stays:** changing the target list keeps the selected ingredients | Issues: [#206](https://github.com/schnillerman/kitchenhowl/issues/206)<br>PRs: [✅ #208](https://github.com/schnillerman/kitchenhowl/pull/208) | Issues: [#1348](https://redirect.github.com/TomBursch/kitchenowl/issues/1348)<br>PRs: [🔄 pull request #1351](https://redirect.github.com/TomBursch/kitchenowl/pull/1351) |
| **All or nothing:** select or deselect all recipe ingredients with one button | Issues: [#207](https://github.com/schnillerman/kitchenhowl/issues/207)<br>PRs: [✅ #208](https://github.com/schnillerman/kitchenhowl/pull/208) | Issues: [#1348](https://redirect.github.com/TomBursch/kitchenowl/issues/1348)<br>PRs: [🔄 pull request #1351](https://redirect.github.com/TomBursch/kitchenowl/pull/1351) |
| **Split a recipe:** after adding, the remaining ingredients are selected | Issues: [#279](https://github.com/schnillerman/kitchenhowl/issues/279)<br>PRs: [✅ #280](https://github.com/schnillerman/kitchenhowl/pull/280) | — |

### 🏠 Households that clean up after themselves
| Feature | KitchenHowl | KitchenOwl upstream |
|---|:---:|:---:|
| **No orphans:** a warning, then the household is removed with all its data when the last admin leaves | Issues: [#87](https://github.com/schnillerman/kitchenhowl/issues/87), [#93](https://github.com/schnillerman/kitchenhowl/issues/93)<br>PRs: [✅ #131](https://github.com/schnillerman/kitchenhowl/pull/131), [✅ #132](https://github.com/schnillerman/kitchenhowl/pull/132) | Issues: [#405](https://redirect.github.com/TomBursch/kitchenowl/issues/405) |
| **Always an admin:** the last admin right stays; the longest-standing member takes over on account deletion | Issues: [#94](https://github.com/schnillerman/kitchenhowl/issues/94), [#99](https://github.com/schnillerman/kitchenhowl/issues/99)<br>PRs: [✅ #133](https://github.com/schnillerman/kitchenhowl/pull/133), [✅ #134](https://github.com/schnillerman/kitchenhowl/pull/134) | Issues: [#405](https://redirect.github.com/TomBursch/kitchenowl/issues/405) |
| **Keep editing** a new household right after creating it | Issues: [#50](https://github.com/schnillerman/kitchenhowl/issues/50)<br>PRs: [✅ #35](https://github.com/schnillerman/kitchenhowl/pull/35) | PRs: [🔄 pull request #1329](https://redirect.github.com/TomBursch/kitchenowl/pull/1329) |
| Specific error messages when creating a household fails | Issues: [#49](https://github.com/schnillerman/kitchenhowl/issues/49)<br>PRs: 🔜 planned | Issues: [#1325](https://redirect.github.com/TomBursch/kitchenowl/issues/1325) |
| Edit and delete in the household menu | Issues: [#51](https://github.com/schnillerman/kitchenhowl/issues/51)<br>PRs: 🔜 planned | Issues: [#1248](https://redirect.github.com/TomBursch/kitchenowl/issues/1248) |

### 📱 Polish
| Feature | KitchenHowl | KitchenOwl upstream |
|---|:---:|:---:|
| **Settings** one tap away in the navigation bar | Issues: [#90](https://github.com/schnillerman/kitchenhowl/issues/90)<br>PRs: [✅ #136](https://github.com/schnillerman/kitchenhowl/pull/136) | — |
| **Choose your server** on the login page | Issues: [#44](https://github.com/schnillerman/kitchenhowl/issues/44)<br>PRs: [✅ #179](https://github.com/schnillerman/kitchenhowl/pull/179) | Issues: [#1340](https://redirect.github.com/TomBursch/kitchenowl/issues/1340)<br>PRs: [🔄 pull request #1341](https://redirect.github.com/TomBursch/kitchenowl/pull/1341) |
| Household settings without the grey box in release builds | Issues: [#46](https://github.com/schnillerman/kitchenhowl/issues/46)<br>PRs: [✅ #31](https://github.com/schnillerman/kitchenhowl/pull/31) | Issues: [#1333](https://redirect.github.com/TomBursch/kitchenowl/issues/1333)<br>PRs: [🔄 pull request #1306](https://redirect.github.com/TomBursch/kitchenowl/pull/1306) |
| **Scroll to the very end:** long pages no longer hide their last entries behind the Android navigation bar | Issues: [#193](https://github.com/schnillerman/kitchenhowl/issues/193)<br>PRs: [✅ #201](https://github.com/schnillerman/kitchenhowl/pull/201) | Issues: [#1324](https://redirect.github.com/TomBursch/kitchenowl/issues/1324) |
| **Title bars stay:** pages no longer scroll behind the Android status bar | Issues: [#222](https://github.com/schnillerman/kitchenhowl/issues/222)<br>PRs: [✅ #223](https://github.com/schnillerman/kitchenhowl/pull/223) | — |
| "Add" and visibility buttons no longer hidden | Issues: [#47](https://github.com/schnillerman/kitchenhowl/issues/47), [#53](https://github.com/schnillerman/kitchenhowl/issues/53)<br>PRs: [✅ #140](https://github.com/schnillerman/kitchenhowl/pull/140), [✅ #22](https://github.com/schnillerman/kitchenhowl/pull/22) | Issues: [#1324](https://redirect.github.com/TomBursch/kitchenowl/issues/1324), [#1334](https://redirect.github.com/TomBursch/kitchenowl/issues/1334)<br>PRs: [🔄 pull request #1310](https://redirect.github.com/TomBursch/kitchenowl/pull/1310), [🔄 pull request #1311](https://redirect.github.com/TomBursch/kitchenowl/pull/1311) |
| A message instead of silence when creating a household fails | Issues: [#48](https://github.com/schnillerman/kitchenhowl/issues/48)<br>PRs: [✅ #141](https://github.com/schnillerman/kitchenhowl/pull/141) | Issues: [#1325](https://redirect.github.com/TomBursch/kitchenowl/issues/1325)<br>PRs: [🔄 pull request #1326](https://redirect.github.com/TomBursch/kitchenowl/pull/1326) |
| **Know your build:** app and server version in the settings | Issues: [#146](https://github.com/schnillerman/kitchenhowl/issues/146)<br>PRs: [✅ #148](https://github.com/schnillerman/kitchenhowl/pull/148) | — |
| **Report with one tap:** a new GitHub issue with app and server version filled in | Issues: [#157](https://github.com/schnillerman/kitchenhowl/issues/157)<br>PRs: [✅ #158](https://github.com/schnillerman/kitchenhowl/pull/158) | — |
| **Lists stay put:** a failed reload keeps the shown data | Issues: [#199](https://github.com/schnillerman/kitchenhowl/issues/199)<br>PRs: [✅ #202](https://github.com/schnillerman/kitchenhowl/pull/202) | Issues: [#239](https://redirect.github.com/TomBursch/kitchenowl/issues/239), [#1130](https://redirect.github.com/TomBursch/kitchenowl/issues/1130), [#1087](https://redirect.github.com/TomBursch/kitchenowl/issues/1087), [#1349](https://redirect.github.com/TomBursch/kitchenowl/issues/1349)<br>PRs: [🔄 pull request #1350](https://redirect.github.com/TomBursch/kitchenowl/pull/1350) |
| **Web app for your phone:** the server image serves KitchenHowl, installable from Safari with its own name and icon | Issues: [#192](https://github.com/schnillerman/kitchenhowl/issues/192)<br>PRs: [✅ #204](https://github.com/schnillerman/kitchenhowl/pull/204) | — |

### 🔄 Taken over from open upstream pull requests
| Feature | KitchenHowl | KitchenOwl upstream |
|---|:---:|:---:|
| **All amounts stay:** imported ingredients keep every quantity and their order | Issues: [#367](https://github.com/schnillerman/kitchenhowl/issues/367)<br>PRs: [✅ #368](https://github.com/schnillerman/kitchenhowl/pull/368) | PRs: [🔄 pull request #1356](https://redirect.github.com/TomBursch/kitchenowl/pull/1356) |
| **Marked correctly:** new ingredients and names with umlauts are recognised in the recipe description | Issues: [#369](https://github.com/schnillerman/kitchenhowl/issues/369)<br>PRs: [✅ #370](https://github.com/schnillerman/kitchenhowl/pull/370) | PRs: [🔄 pull request #1357](https://redirect.github.com/TomBursch/kitchenowl/pull/1357) |
| **Readable imports:** pages without a declared character set keep their umlauts | Issues: [#371](https://github.com/schnillerman/kitchenhowl/issues/371)<br>PRs: [✅ #372](https://github.com/schnillerman/kitchenhowl/pull/372) | PRs: [🔄 pull request #1282](https://redirect.github.com/TomBursch/kitchenowl/pull/1282) |
| **Mixed numbers** such as 1½ are read as one amount | Issues: [#373](https://github.com/schnillerman/kitchenhowl/issues/373)<br>PRs: [✅ #374](https://github.com/schnillerman/kitchenhowl/pull/374) | PRs: [🔄 pull request #1313](https://redirect.github.com/TomBursch/kitchenowl/pull/1313) |
| **Fewer refused pages:** recipes are fetched like a browser does | Issues: [#375](https://github.com/schnillerman/kitchenhowl/issues/375)<br>PRs: [✅ #376](https://github.com/schnillerman/kitchenhowl/pull/376) | PRs: [🔄 pull request #1265](https://redirect.github.com/TomBursch/kitchenowl/pull/1265) |
| **Kitchen units** such as tbsp, tin or bunch count as quantity, not as part of the name | Issues: [#377](https://github.com/schnillerman/kitchenhowl/issues/377)<br>PRs: [✅ #378](https://github.com/schnillerman/kitchenhowl/pull/378) | PRs: [🔄 pull request #1122](https://redirect.github.com/TomBursch/kitchenowl/pull/1122) |
| **Meal plan offline:** changes made offline are sent later | Issues: [#379](https://github.com/schnillerman/kitchenhowl/issues/379)<br>PRs: [✅ #380](https://github.com/schnillerman/kitchenhowl/pull/380) | PRs: [🔄 pull request #1339](https://redirect.github.com/TomBursch/kitchenowl/pull/1339) |
| **Right day:** planning and deleting respect your time zone | Issues: [#381](https://github.com/schnillerman/kitchenhowl/issues/381)<br>PRs: [✅ #382](https://github.com/schnillerman/kitchenhowl/pull/382) | PRs: [🔄 pull request #1230](https://redirect.github.com/TomBursch/kitchenowl/pull/1230) |
| **Starts without the login provider:** the server no longer crashes when OIDC discovery fails | Issues: [#383](https://github.com/schnillerman/kitchenhowl/issues/383)<br>PRs: [✅ #384](https://github.com/schnillerman/kitchenhowl/pull/384) | PRs: [🔄 pull request #1304](https://redirect.github.com/TomBursch/kitchenowl/pull/1304) |
| **Complete export:** expenses keep description and statistics flag | Issues: [#385](https://github.com/schnillerman/kitchenhowl/issues/385)<br>PRs: [✅ #386](https://github.com/schnillerman/kitchenhowl/pull/386) | PRs: [🔄 pull request #1270](https://redirect.github.com/TomBursch/kitchenowl/pull/1270) |
| **Every currency:** all ISO 4217 currencies for households | Issues: [#387](https://github.com/schnillerman/kitchenhowl/issues/387)<br>PRs: [✅ #388](https://github.com/schnillerman/kitchenhowl/pull/388) | PRs: [🔄 pull request #1289](https://redirect.github.com/TomBursch/kitchenowl/pull/1289) |
| **Newer translations** from the upstream translation project | Issues: [#389](https://github.com/schnillerman/kitchenhowl/issues/389)<br>PRs: [✅ #390](https://github.com/schnillerman/kitchenhowl/pull/390) | PRs: [🔄 pull request #1272](https://redirect.github.com/TomBursch/kitchenowl/pull/1272) |
| **English parser only:** with `NLP_IF_EN`, other languages skip it | Issues: [#391](https://github.com/schnillerman/kitchenhowl/issues/391)<br>PRs: [✅ #392](https://github.com/schnillerman/kitchenhowl/pull/392) | PRs: [🔄 pull request #1315](https://redirect.github.com/TomBursch/kitchenowl/pull/1315) |
| **Large collections:** recipes load faster | Issues: [#393](https://github.com/schnillerman/kitchenhowl/issues/393)<br>PRs: [✅ #394](https://github.com/schnillerman/kitchenhowl/pull/394) | PRs: [🔄 pull request #1108](https://redirect.github.com/TomBursch/kitchenowl/pull/1108) |
| **AI sorts for you:** MCP clients can list and create categories, sort many items at once, change an item's name, icon or category and delete items | Issues: [#405](https://github.com/schnillerman/kitchenhowl/issues/405)<br>PRs: [✅ #406](https://github.com/schnillerman/kitchenhowl/pull/406) | PRs: [🔄 pull request #1233](https://redirect.github.com/TomBursch/kitchenowl/pull/1233) |
| **AI keeps house:** MCP clients can create, read, change and delete items, categories, households and recipes; deleting a household asks for its name | Issues: [#408](https://github.com/schnillerman/kitchenhowl/issues/408)<br>PRs: [✅ #410](https://github.com/schnillerman/kitchenhowl/pull/410) | — |

✅ included, 🔜 planned here, 🔄 offered to upstream, 📝 upstream draft, — not offered yet.
Details: [releases](https://github.com/schnillerman/kitchenhowl/releases) and [issues](https://github.com/schnillerman/kitchenhowl/issues?q=is%3Aissue).

> **Switching a server:** the fork adds database migrations (list sorting, default list, category order, hidden categories, shared lists, the Omni list);
> [upstream pull request 1307](https://redirect.github.com/TomBursch/kitchenowl/pull/1307) describes how to go back.

## 🚧 Planned

| Planned | Issue |
|---|:---:|
| **Your own set:** switch optional features on and off per server and household | [#281](https://github.com/schnillerman/kitchenhowl/issues/281) |
| List controls stay visible while scrolling | [#290](https://github.com/schnillerman/kitchenhowl/issues/290) |
| Two web tabs stay signed in | [#262](https://github.com/schnillerman/kitchenhowl/issues/262) |
| Steps of imported recipes stay apart | [#263](https://github.com/schnillerman/kitchenhowl/issues/263) |
| Size and time limits for fetched recipe pages | [#264](https://github.com/schnillerman/kitchenhowl/issues/264) |

All issues of [milestone v0.9.1+howl.1.3](https://github.com/schnillerman/kitchenhowl/milestone/4) are done.

<br>

---
---

<h2 align="center">⬇️ Upstream: the README of KitchenOwl ⬇️</h2>
<p align="center"><em>Everything below comes unchanged from <a href="https://github.com/TomBursch/kitchenowl">TomBursch/kitchenowl</a>;
its badges, store links and apps refer to upstream.</em></p>

---
---

<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./docs/docs/img/icon.png">
    <img width="128" src="./docs/docs/img/logo.png" alt="KitchenOwl">
  </picture>
</h1>
<p align="center">
  <p align="center">A smart grocery list and recipe manager.</p>
</p>

<h4 align="center">
  <a href="https://kitchenowl.org">Website</a> |
  <a href="https://docs.kitchenowl.org">Docs</a> |
  <a href="https://docs.kitchenowl.org/latest/self-hosting/">Self-Hosting</a> |
  <a href="https://matrix.to/#/#kitchenowl:matrix.org">Matrix</a>
</h4>

<h4 align="center">
  <a href="https://github.com/TomBursch/kitchenowl">
    <img alt="Stars" src="https://img.shields.io/github/stars/tombursch/kitchenowl" />
  </a>
  <a href="https://hosted.weblate.org/engage/kitchenowl/">
    <img alt="Translation" src="https://hosted.weblate.org/widgets/kitchenowl/-/kitchenowl/svg-badge.svg" />
  </a>
  <a href="https://matrix.to/#/#kitchenowl:matrix.org">
    <img alt="Matrix" src="https://img.shields.io/matrix/kitchenowl:matrix.org">
  </a>
  <a href="LICENSE">
    <img alt="License" src="https://img.shields.io/github/license/TomBursch/kitchenowl" />
  </a>
  <a href="https://github.com/TomBursch/kitchenowl/releases">
    <img alt="GitHub release (latest by date)" src="https://img.shields.io/github/v/release/tombursch/kitchenowl">
  </a>
  <a href="https://hub.docker.com/repository/docker/tombursch/kitchenowl">
    <img alt="Docker pulls" src="https://img.shields.io/docker/pulls/tombursch/kitchenowl" />
  </a>
</h4>

<div align="center">
  <a href='https://play.google.com/store/apps/details?id=com.tombursch.kitchenowl'>
    <img alt='Get it on Google Play' src='docs/docs/img/badges/playstore.png' height="50" />
  </a>
  <a href='https://f-droid.org/packages/com.tombursch.kitchenowl/'>
    <img alt='Get it on F-Droid' src='docs/docs/img/badges/f-droid.png' height="50"/>
  </a>
  <a href='https://apps.apple.com/app/kitchenowl/id1557453670'>
    <img alt='Get it on the AppStore' src='docs/docs/img/badges/appstore.png' height="50" />
  </a>
  <a href='https://my.home-assistant.io/redirect/hacs_repository/?owner=TomBursch&repository=kitchenowl-ha&category=integration'>
    <img alt='Get it on the Home Assistant Community Store' src='docs/docs/img/badges/hacs_repository.svg' height="50" />
  </a>
</div>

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
