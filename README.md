# Fieldkit [Forever]

A small profession helper for WoW Forever. It shows your professions and skill, the recipes you know, and (in later versions) which recipes are useful to your character and which to learn next.

Fieldkit opens next to the profession window automatically.

## Commands

- `/fk` or `/fieldkit` show or hide the window
- `/fk config` settings window
- `/fk list` show or hide the gathering list
- `/fk auto` open together with the profession window on or off
- `/fk reset` reset the window position
- `/fk x 10` move the docked window 10 pixels further right (negative = left)
- `/fk api` show which profession functions this client offers

## Version 0.4.0

- New: gathering list. A small window that stays on screen with one block per profession: the target recipe and amount, then every material you still need, marked Gather (you can gather it with your own gathering profession and skill), Vendor (thread, flux, vials, spices; prices are remembered at vendors), Make (you make it yourself, for example bars, and its materials are listed too) or AH (auction house or loot). What is in your bags (and bank, if switched on) is subtracted; complete lines disappear.
- Which recipes: the ones you tick with the Blizzard "Track recipe" box in the profession window (right-click a recipe line in the list to untick it). A profession without a chosen recipe shows one grey suggestion, the best recipe for your character (gear upgrade first, then the best consumable, otherwise a recipe that still gives skill points); a click puts it on the list. Shift + right-click in "Useful now" works as well. Mouse wheel on a recipe line changes the amount.
- The list can be moved (title bar) and resized (corner). Click a profession name to fold it in, the box in front of it takes it off the list. Hidden in combat unless switched on.
- New: settings window (/fk config, right-click the FK button or the minimap button, Esc > Options > AddOns) with tooltips on every switch: open with the profession window, FK button, minimap button, gathering list options, professions on the list, trainer reminder at the skill cap, note in item tooltips, how far "Soon" looks ahead.
- New: minimap button. Left-click shows or hides the gathering list, right-click opens the settings, drag moves it.
- New: info window explaining the list and the buttons.
- Texts of the new parts in English and German.
- New files: restart the game once (a /reload is not enough).

## Version 0.3.0

- New: "Learn next" tab. For each of your professions it shows the trainer recipes you can learn now, the ones coming in the next 25 skill points, and the ones that need the next rank. The number on the right is the skill needed.
- Point at a recipe for the cost, the skill-up colours, the trainers that teach it (your zone and the capital cities first, with map coordinates) and whether the item makes your character stronger.
- Next rank (Journeyman, Expert, Artisan): skill and level needed and where to train it. Expert Cooking and First Aid come from a book, Artisan from a quest.
- At a trainer Fieldkit remembers what that trainer really teaches (skill, cost) and uses it instead of the bundled data. Values marked "~" are estimates until then.
- Trainer data from ForeverDB.net (https://foreverdb.net), see TrainerData.lua. A new file: restart the game once (a /reload is not enough).

## Version 0.2.4

- Click a recipe line to open that recipe in the Blizzard profession window.
- Shift+click a recipe line to put the item link into the chat.

## Version 0.2.3

- Food rating recognises every buff in the tooltip: stats (English and German) and experience bonus, not only "Well Fed".
- `/fk food` shows how Fieldkit reads each food; `/fk foodraw` also prints the tooltip text.

## Version 0.2.2

- Food, potions and bandages are compared with each other. The best one you can make stays green, weaker ones get a yellow number.
- Tooltip shows the effect (health, mana, Well Fed) and names the better recipe.

## Version 0.2.1

- The number is now counted by Fieldkit itself from the reagents in your bags, so it is always the real amount you can make right now.
- Tooltip lists each reagent with "in bags / needed".

## Version 0.2.0

- Useful now: each recipe shows how many you can make from your bags. Green number = makes you stronger right now, red = no bonus right now.
- Tooltip on each recipe line: the item plus what it changes compared with what you wear (stat by stat), or why it does not help.
- Simple stat weights per class (paladin tuned for tanking). Gear checks armor type, weapon type, shields and level.
- Counts update when your bags change.

## Version 0.1.7

- Profession icons removed from the Fieldkit window. The tabs of the Blizzard profession window already switch Fieldkit to the matching profession.

## Version 0.1.6

- Docks to the right of the tabs on the right side of the profession window (measured automatically).
- `/fk x <pixels>` fine-tunes the distance.

## Version 0.1.5

- Clicking a profession icon opens that profession and shows only its recipes under "Useful now". The selected icon is marked.
- Fieldkit follows the profession that is open in the Blizzard window.

## Version 0.1.4

- Fix: every profession showed all recipes. Each recipe is now sorted to its own profession. Old mixed lists are cleared once.

## Version 0.1.3

- Window now docks exactly at the top right corner of the profession window (no overlap).
- Campfire (Lagerfeuer) only appears under Cooking, not under every profession.

## Version 0.1.2

- Window background is now fully opaque.

## Version 0.1.1

- Fix: load error "unknown event TRADE_SKILL_UPDATE" on Forever. Events are now registered safely.
- Recipe scan also works with the newer profession interface (C_TradeSkillUI).
- `/fk api` shows more details.

## Version 0.1.0

- Overview: professions, skill, gathering marker, trainer reminder at the skill cap
- Recipes are read whenever a profession window opens and saved per character
- Useful now: all known recipes with skill-up colour and how many you can make
- Learn next: placeholder
- FK button on the profession window to show or hide Fieldkit
- Hidden in combat

## Data

Trainer recipes, ranks and trainer locations: Data from ForeverDB.net (https://foreverdb.net).

## License

GPL-3.0-or-later. Author: Andreaswagner-ux.
