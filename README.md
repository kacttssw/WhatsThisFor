# WhatsThisFor (WTF)

**Know what an item is used for before you sell it.**

WhatsThisFor is a free addon by Kacttus Software for World of Warcraft: Forever. Hover over an item to see how many recipes and quests use it. Press **Left Alt** to see the list, including required quantities, profession skill levels and quest givers.

## Install

1. [Download WhatsThisFor for WoW Forever from CurseForge](https://www.curseforge.com/wow/addons/whatsthisfor).
2. Close WoW and extract the downloaded ZIP into `_forever_/Interface/AddOns/`. If updating, replace the previous WhatsThisFor folder.
3. Check that `Interface/AddOns/WhatsThisFor/WhatsThisFor.toc` exists. The source archive is for developers.
4. Start the game, enable **WhatsThisFor (WTF)** in AddOns and type `/wtf 2589`.

Linen Cloth should show **19 uses** in the bundled data, with 14 recipes and 5 quests. No separate ForeverDB installation or API key is required.

## Find an item

| Action | Result |
| --- | --- |
| Hover over an item outside the action bars and press Left Alt | Open its uses without clicking |
| Type `/wtf` | Open the window and drag in an item, paste a link or enter an ID |
| Type `/wtf linen` | Search English item names, even for items outside your bags |
| Hover over a result or the item icon | Inspect the native item tooltip when available |
| Hover over a recipe or quest | See reagents or required items, quest givers and known zones |
| Click Back | Return to the same page and scroll position |
| Click Credits twice | View credits and return to your previous lookup |

Search ranks exact matches first, then names that start with your query, then other matches. Click a match to inspect it. Lists show up to 24 results per page.

## Change the shortcut

Open **Options → Keybindings → AddOns → WhatsThisFor** and set **Look up hovered item**. Clearing a custom binding disables the shortcut. Open `/wtf` to restore Left Alt. The preference follows your account or character binding set.

The shortcut and its tooltip hint are available only for items with at least one known use outside the action bars. Tooltips still show the count in all cases.

## What counts as a use?

Each recipe or quest ID counts once, regardless of quantity, faction or character progress. A question mark indicates an unknown quantity. Zero uses means the bundled data has no matching recipe or quest. An item may still have other uses.

The English name search covers bundled names and names resolved by the game in the current session. If a name is missing, try the item link or ID. Some quest quantities come from Classic and can differ in Forever.

## Project

[GitHub repository](https://github.com/kacttssw/WhatsThisFor) · [Report an issue](https://github.com/kacttssw/WhatsThisFor/issues)

See the [changelog](CHANGELOG.md) and [build, testing and bug reporting guide](CONTRIBUTING.md).

## License and credits

Copyright (C) 2026 WhatsThisFor contributors. You may redistribute and modify this project under GNU GPL version 3 only. No warranty. See WhatsThisFor/LICENSE.txt and COPYING.txt. Open Credits or type `/wtf credits` in game.

Data from ForeverDB.net (https://foreverdb.net). Its additional attribution term applies to its material. See WhatsThisFor/ForeverDB-LICENSE.txt and NOTICE.txt. The snapshot preserves original notices for CMaNGOS and QuestieDB. World of Warcraft belongs to Blizzard Entertainment.

